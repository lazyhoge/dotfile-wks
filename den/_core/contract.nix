# 層の間 (OS の側と home の側) の約束の正本。仕組み (core) は機能の名前を知らない。
#
# home が自分で持てるものは home が持つ。root でしか用意できないものだけが約束として残り、
# OS の側が「用意した機能」の印 (/etc/strata/host.json) を置き、home の側が必要な機能 (strata.host.requires)
# を宣言して、適用の時点で突き合わせる。機能の名前は、中身が自分で名乗る (名前の一覧は持たない)。
#
#   NixOS         : den/_core/nixos/host.nix が印を置く (中身が strata.host.provides.<名前> = true で名乗ったもの)
#   NixOS 以外    : home が持つ strata-setup-host (den/_core/home/setup-host.nix) が、root で印を置く
#                   (requires の名前ごとに、中身が strata.host.provisioners.<名前> に書いた手順を流す)
#   適用の時点    : den/_core/home/host-os.nix の activation が、印を読んで mkStampCheck の検査を走らせる
rec {
  # 印の形の版。形を変えて古い印と読み違えうるときに上げる
  #   版 1: contract・features
  #   版 2: 版 1 + nixpkgs (OS の nixpkgs の版。NixOS が置く印だけが持つ。OS と home は別々に更新されるので、
  #         離れていないかを適用の時点で見る)
  # 読む側 (mkStampCheck) は版 1 も版 2 も読める (OS と home の更新の時期がずれるので、古い OS の印を新しい home が読む)。
  version = 2;
  # 読める印の版
  readableVersions = [
    1
    2
  ];

  # 印の中身 (JSON)。features は OS の側が用意した機能の名前。
  # nixpkgs は { release; version; } (例: { release = "26.05"; version = "26.05.20261211.d80303f"; })。
  # NixOS 以外は OS の nixpkgs が無いので null (載せない)
  mkStampText =
    {
      features,
      nixpkgs ? null,
    }:
    builtins.toJSON (
      {
        contract = version;
        inherit features;
      }
      // (if nixpkgs == null then { } else { inherit nixpkgs; })
    );

  # nixpkgs を載せない印 (NixOS 以外の strata-setup-host が置く)
  stampText = provided: mkStampText { features = provided; };

  # 適用の時点の検査。印を読み、requirements の機能が全部在り、contract が読めるかを見る。
  # 印に nixpkgs.release があり、release (この home の nixpkgs の release) と違うときも知らせる
  # (Hyprland は home の版、GPU のドライバは OS の版を使うので、離れると描画が壊れうる)。
  # 見るのは release だけで、同じ release の中の離れは見ない。release が null なら見ない。要求が無い home は何も見ない。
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
      release ? null,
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
        nixpkgs_problem=0
        if [ ! -r "$stamp" ]; then
          problems+=("OS の側の印が無い ($stamp)")
          missing=("''${required[@]}")
        elif ! provided="$(jq -r 'if ${
          builtins.concatStringsSep " or " (map (v: ".contract == ${toString v}") readableVersions)
        } then .features | join(" ") else error("contract") end' "$stamp" 2>/dev/null)"; then
          problems+=("OS の側の印を読めない、または contract が合わない ($stamp。この home は contract ${
            builtins.concatStringsSep "・" (map toString readableVersions)
          } を読める)")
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
          ${
            if release == null then
              ""
            else
              ''
                # 版 1 の印と、nixpkgs を載せない版 2 の印 (NixOS 以外) は、nixpkgs の情報なし (何も言わない)
                stamp_release="$(jq -r '.nixpkgs.release // ""' "$stamp")"
                stamp_nixpkgs="$(jq -r '.nixpkgs.version // ""' "$stamp")"
                if [ -n "$stamp_release" ] && [ "$stamp_release" != ${pkgs.lib.escapeShellArg release} ]; then
                  nixpkgs_problem=1
                  problems+=("nixpkgs の版が OS の側と離れている: OS = $stamp_release (''${stamp_nixpkgs:-版の文字列なし})、この home = ${release}。Hyprland は home の版、GPU のドライバは OS の版を使うので、離れると描画が壊れうる")
                fi
              ''
          }
        fi

        [ "''${#problems[@]}" -gt 0 ] || exit 0

        {
          if [ "''${#missing[@]}" -gt 0 ]; then
            echo "strata: この home が頼る OS の側の用意が足りない"
          else
            echo "strata: OS の側と、この home の nixpkgs の版が離れている"
          fi
          for p in "''${problems[@]}"; do echo "  - $p"; done
          for f in "''${missing[@]}"; do
            echo "  直し方 ($f): ${fix}"
          done
          if [ "$nixpkgs_problem" -eq 1 ]; then
            echo "  直し方 (nixpkgs): 機械の flake とユーザの flake の strata をそれぞれ nix flake update strata で揃える"
          fi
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
