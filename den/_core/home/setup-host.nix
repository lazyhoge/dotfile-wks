# NixOS 以外 (Ubuntu など) の OS の側の用意を、root で1回打つコマンド (strata-setup-host)。
# NixOS では OS の側の用意を NixOS の設定が持つので、これは入らない (strata.hostOs = genericLinux のときだけ)。
# することは3つ。何度打っても同じ結果になる。
#   (a) GPU の初回設定 (home-manager の non-nixos-gpu-setup)
#   (b) この home が必要とする機能 (strata.host.requires) の手順 (strata.host.provisioners) を、名前の順に流す。
#       手順は中身が持つ (例: Hyprland はログイン画面の項目と起動役を置く)。仕組みは機能の名前を知らない
#   (c) 印 (/etc/strata/host.json) を置く。適用の時点の検査が読む
# requires にあるのに provisioners に無い機能があると、genericLinux の評価が止まる (assertion)。
#
# 手順で使える変数:
#   $sessions  ログイン画面の項目の置き先 (既定 /usr/local/share/wayland-sessions)
#   $libexec   起動役の置き先 (既定 /usr/local/libexec)
#
# 試験用の差し替え:
#   STRATA_SESSIONS_DIR  項目の置き先 (既定 /usr/local/share/wayland-sessions)
#   STRATA_LIBEXEC_DIR   起動役の置き先 (既定 /usr/local/libexec)
#   STRATA_HOST_STAMP    印の置き先 (既定 /etc/strata/host.json。適用の時点の検査と同じ変数)
#   STRATA_SETUP_UNPRIVILEGED=1  root の確認と GPU の設定 (a) を飛ばす
{
  config,
  lib,
  pkgs,
  ...
}:
let
  contract = import ../contract.nix;
  # 名前の順 (重複は1つに)
  requirements = lib.unique (lib.sort lib.lessThan config.strata.host.requires);
  provisioners = config.strata.host.provisioners;
  missing = lib.filter (f: !(provisioners ? ${f})) requirements;

  stamp = pkgs.writeText "strata-host.json" (contract.stampText requirements);

  setupHost = pkgs.writeShellApplication {
    name = "strata-setup-host";
    text = ''
      sessions="''${STRATA_SESSIONS_DIR:-/usr/local/share/wayland-sessions}"
      libexec="''${STRATA_LIBEXEC_DIR:-/usr/local/libexec}"
      stamp="''${STRATA_HOST_STAMP:-/etc/strata/host.json}"

      if [ -z "''${STRATA_SETUP_UNPRIVILEGED:-}" ]; then
        if [ "$(id -u)" -ne 0 ]; then
          echo "strata-setup-host は root で打つ。次で打ち直す: sudo $0" >&2
          exit 1
        fi
        # (a) GPU の初回設定
        ${lib.getExe config.targets.genericLinux.gpu.setupPackage}
      fi

      # (b) ログイン画面の項目
      ${lib.concatMapStrings (f: provisioners.${f} or "") requirements}
      # (c) 印
      install -D -m 0644 ${stamp} "$stamp"

      echo "strata-setup-host: 済んだ (項目 = $sessions, 起動役 = $libexec, 印 = $stamp, 機能 = ${lib.concatStringsSep " " requirements})" >&2
    '';
  };
in
{
  options.strata.setupHost = lib.mkOption {
    type = lib.types.package;
    readOnly = true;
    internal = true;
    description = "strata-setup-host (NixOS 以外のときだけ使える。試験が走らせる)";
  };

  config = lib.mkMerge [
    { strata.setupHost = setupHost; }
    (lib.mkIf (config.strata.hostOs == "genericLinux") {
      home.packages = [ setupHost ];
      assertions = [
        {
          assertion = missing == [ ];
          message = "strata.host.requires にあるのに strata.host.provisioners に手順が無い機能がある: ${lib.concatStringsSep " " missing} (genericLinux では strata-setup-host が root で用意する手順が要る。機能の側で strata.host.provisioners.<名前> を書く)";
        }
      ];
    })
  ];
}
