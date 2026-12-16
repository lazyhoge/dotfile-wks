# 層の間 (OS の側と home の側) の約束の正本。
#
# home が自分で持てるものは home が持つ。root でしか用意できないものだけが約束として残り、
# OS の側が「用意した機能」の印 (/etc/strata/host.json) を置き、home の側が必要な機能 (strata.hostRequirements)
# を宣言して、適用の時点と評価の時点で突き合わせる。
#
#   NixOS         : features/core/nixos/host-stamp.nix が印を置く (有効な機能から作る)
#   NixOS 以外    : home が持つ strata-setup-host (features/host-os/setup-host.nix) が、root で印を置く
#   適用の時点    : features/host-os/home.nix の activation が、印を読んで mkStampCheck の検査を走らせる
#   評価の時点    : lib/default.nix の mkHost が、home の要求を NixOS の有効な機能と突き合わせる
rec {
  # 印の形の版。形を変えて古い印と読み違えうるときに上げる
  version = 1;

  # 約束に載る機能 (home の側に相手がある機能)。足すときは、setup-host の provisioners にも足す
  # (足さないと評価が落ちる)。home の機能は、OS の側の用意が要るとき strata.hostRequirements に自分の名前を足す。
  features = [ "hyprland" ];

  # 印の中身 (JSON)。features は OS の側が用意した機能の名前
  stampText =
    provided:
    builtins.toJSON {
      contract = version;
      features = provided;
    };

  # 適用の時点の検査。印を読み、requirements の機能が全部在り、contract が合うかを見る。
  # 足りないときは、足りないものと直し方を stderr に出す。既定は警告だけで 0 を返し (共有の機械で、root を
  # 持たないユーザが自分の home を当てられなくなるのを避ける)、strict なら 1 を返す。
  # 印の場所は環境変数 STRATA_HOST_STAMP で差し替えられる (試験用。strata-host-os-check の STRATA_NIXOS_MARKER と同じ作り)。
  #   fix: 直し方の文。足りない機能の名前は $f に入っている (シェルの文として展開される)
  mkStampCheck =
    {
      pkgs,
      requirements,
      strict,
      fix,
    }:
    pkgs.writeShellApplication {
      name = "strata-host-stamp-check";
      runtimeInputs = [ pkgs.jq ];
      text = ''
        stamp="''${STRATA_HOST_STAMP:-/etc/strata/host.json}"
        required=(${pkgs.lib.escapeShellArgs requirements})
        [ "''${#required[@]}" -gt 0 ] || exit 0

        problems=()
        provided=""
        if [ ! -r "$stamp" ]; then
          problems+=("OS の側の印が無い ($stamp)")
          missing=("''${required[@]}")
        elif ! provided="$(jq -r 'if .contract == ${toString version} then .features | join(" ") else error("contract") end' "$stamp" 2>/dev/null)"; then
          problems+=("OS の側の印を読めない、または contract が合わない ($stamp。この home は contract ${toString version})")
          missing=("''${required[@]}")
        else
          missing=()
          for f in "''${required[@]}"; do
            case " $provided " in
              *" $f "*) ;;
              *) missing+=("$f") ;;
            esac
          done
          [ "''${#missing[@]}" -eq 0 ] || problems+=("OS の側が用意していない機能: ''${missing[*]}")
        fi

        [ "''${#problems[@]}" -gt 0 ] || exit 0

        {
          echo "strata: この home が頼る OS の側の用意が足りない"
          for p in "''${problems[@]}"; do echo "  - $p"; done
          for f in "''${missing[@]}"; do
            echo "  直し方 ($f): ${fix}"
          done
        } >&2
        ${
          if strict then
            ''
              echo "strata.strictHostCheck = true なので、適用を止める" >&2
              exit 1
            ''
          else
            ''
              echo "適用は続ける (止めるには strata.strictHostCheck = true)" >&2
            ''
        }
      '';
    };
}
