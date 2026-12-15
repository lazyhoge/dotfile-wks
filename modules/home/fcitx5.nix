{
  config,
  lib,
  pkgs,
  ...
}:

# home-manager 側の fcitx5 + mozc (NixOS 側 lh.desktop.fcitx5 と、どちらか一方だけを有効にする)。
#
# 宣言の置き場は、home-manager の i18n.inputMethod.fcitx5.settings (~/.config/fcitx5 ごと
# store への symlink にする) を使わず、プロファイルの etc/xdg/fcitx5 に置き、
# XDG_CONFIG_DIRS で fcitx5 に渡す。NixOS 側 (/etc/xdg/fcitx5) と同じ形である。
# 理由: fcitx5 は profile を毎回 ~/.config/fcitx5 へ書き戻すので、~/.config/fcitx5 を
# 読み取り専用にすると書き戻しが全部失敗し、GUI (fcitx5-configtool) での変更も保存できない。
# 宣言は ~/.config 側に負けるので、照合 (hyprland/fcitx5.nix) でずれを知らせる。
# 値の正本は modules/shared/fcitx5-settings.nix。
let
  cfg = config.lh.fcitx5;
  shared = import ../shared/fcitx5-settings.nix pkgs;
  iniFormat = pkgs.formats.ini { };

  declared = pkgs.linkFarm "lh-fcitx5-declared" {
    "etc/xdg/fcitx5/profile" = iniFormat.generate "fcitx5-profile" shared.inputMethod;
  };
  configDirs = "${declared}/etc/xdg";
  launcher = pkgs.writeShellApplication {
    name = "lh-fcitx5";
    text = ''
      export XDG_CONFIG_DIRS="${configDirs}''${XDG_CONFIG_DIRS:+:$XDG_CONFIG_DIRS}"
      exec ${config.i18n.inputMethod.package}/bin/fcitx5 "$@"
    '';
  };
in
{
  options.lh.fcitx5 = {
    enable = lib.mkEnableOption "home-manager 側の fcitx5 + mozc の日本語入力 (NixOS 側の lh.desktop.fcitx5 は無効にする)";

    declaredDir = lib.mkOption {
      type = lib.types.str;
      default = "/etc/xdg/fcitx5";
      description = "宣言の置き場。hyprland の照合が、~/.config 側と比べる相手。NixOS 側の宣言なら /etc/xdg/fcitx5。";
    };

    command = lib.mkOption {
      type = lib.types.str;
      default = "fcitx5";
      description = "Hyprland の exec-once が打つ起動コマンド。";
    };
  };

  config = lib.mkIf cfg.enable {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        inherit (shared) addons;
        waylandFrontend = true;
        # settings は使わない (上の理由)。
      };
    };

    lh.fcitx5 = {
      declaredDir = "${configDirs}/fcitx5";
      # 起動は Hyprland の exec-once のまま (理由は hyprland/config.nix)。
      # NixOS が設定した XDG_CONFIG_DIRS の前に足す。Hyprland の設定は $ を変数として読むので、小さな起動スクリプトにする。
      command = lib.getExe launcher;
    };

    # home-manager の i18n.inputMethod が作る unit は自動起動しない (二重に起動せず、switch で再起動もされない)。
    systemd.user.services.fcitx5-daemon.Install.WantedBy = lib.mkForce [ ];

    # GNOME (NixOS・Ubuntu とも) は XDG autostart で起動する。NixOS 側の fcitx5 モジュールが
    # /etc/xdg/autostart に置いていたものの代わり。Hyprland は autostart を読まず exec-once で起動するので、
    # 二重には起動しない。OnlyShowIn で GNOME に限る。
    xdg.configFile."autostart/lh-fcitx5.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Fcitx 5
      Exec=${lib.getExe launcher}
      OnlyShowIn=GNOME;
      X-GNOME-AutoRestart=false
      NoDisplay=true
    '';

    # fcitx5-configtool は fcitx5-with-addons (home.packages に入る) が bin/fcitx5-config-qt として含むので、別に足さない
    # (足すと buildEnv で bin が衝突する)。
  };
}
