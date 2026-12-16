# NixOS 以外 (Ubuntu など) の OS の側の用意を、root で1回打つコマンド (strata-setup-host)。
# NixOS では OS の側の用意を NixOS の設定が持つので、これは入らない (strata.hostOs = genericLinux のときだけ)。
# することは3つ。何度打っても同じ結果になる。
#   (a) GPU の初回設定 (home-manager の non-nixos-gpu-setup)
#   (b) ログイン画面の項目 (/usr/local/share/wayland-sessions/strata-hyprland.desktop) と、
#       その起動役 (/usr/local/libexec/strata-hyprland-launch) を置く
#   (c) 印 (/etc/strata/host.json) を置く。適用の時点の検査が読む
# 置く項目は、この home が必要とする機能 (strata.hostRequirements) のものだけ。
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
  contract = import ../../lib/host-contract.nix;
  requirements = config.strata.hostRequirements;

  # 機能ごとの、root で置くもの。contract.features の全部に在ること (無ければ評価が落ちる)
  sessionEntry = import ../hyprland/session-entry.nix pkgs;
  provisioners = {
    # 起動役は中身を写す (store への symlink にしない。home の世代が消えても残るように)。
    # 項目の Exec は、置いた起動役の絶対パス
    hyprland = ''
      install -D -m 0755 ${sessionEntry.launcher}/libexec/${sessionEntry.launcherName} \
        "$libexec/${sessionEntry.launcherName}"
      install -d "$sessions"
      sed "s|@launcher@|$libexec/${sessionEntry.launcherName}|" ${sessionEntry.desktopTemplate} \
        > "$sessions/${sessionEntry.name}.desktop"
      chmod 0644 "$sessions/${sessionEntry.name}.desktop"
    '';
  };
  provision = lib.genAttrs contract.features (f: provisioners.${f});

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
      ${lib.concatMapStrings (f: provision.${f}) requirements}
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
    (lib.mkIf (config.strata.hostOs == "genericLinux") { home.packages = [ setupHost ]; })
  ];
}
