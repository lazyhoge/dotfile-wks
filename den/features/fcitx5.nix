# 機能 fcitx5 (aspect strata.fcitx5): fcitx5 + mozc の日本語入力。値の正本は _fcitx5/shared.nix。
# OS の分は機械の aspect が、home の分はユーザの aspect が選ぶ。
let
  shared = import ./_fcitx5/shared.nix;
in
{
  strata.fcitx5 = {
    # NixOS 側の fcitx5。選ぶと GNOME の ibus (strata.gnome) は使われず、全セッションで fcitx5 になる
    # (gnome は i18n.inputMethod.type を mkDefault で ibus にするので、ここの値が勝つ)。
    # home-manager 側 (下の home の分) は Hyprland のセッション用で、GNOME は OS 側の ibus + mozc を使う。
    nixos =
      { pkgs, ... }:
      let
        s = shared pkgs;
      in
      {
        i18n.inputMethod = {
          enable = true;
          type = "fcitx5";
          fcitx5 = {
            inherit (s) addons;
            waylandFrontend = true;
            settings.inputMethod = s.inputMethod;
          };
        };

        environment.systemPackages = [ pkgs.kdePackages.fcitx5-configtool ];
      };

    # home-manager 側の fcitx5 + mozc (Hyprland のセッション用。GNOME のセッションは OS の側の ibus + mozc を使う)。
    #
    # 宣言の置き場は、home-manager の i18n.inputMethod.fcitx5.settings (~/.config/fcitx5 ごと
    # store への symlink にする) を使わず、プロファイルの etc/xdg/fcitx5 に置き、
    # XDG_CONFIG_DIRS で fcitx5 に渡す。NixOS 側 (/etc/xdg/fcitx5) と同じ形である。
    # 理由: fcitx5 は profile を毎回 ~/.config/fcitx5 へ書き戻すので、~/.config/fcitx5 を
    # 読み取り専用にすると書き戻しが全部失敗し、GUI (fcitx5-configtool) での変更も保存できない。
    # 宣言は ~/.config 側に負けるので、照合 (_hyprland/home/fcitx5.nix) でずれを知らせる。
    # 値の正本は _fcitx5/shared.nix。
    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        s = shared pkgs;
        iniFormat = pkgs.formats.ini { };

        declared = pkgs.linkFarm "strata-fcitx5-declared" {
          "etc/xdg/fcitx5/profile" = iniFormat.generate "fcitx5-profile" s.inputMethod;
        };
        configDirs = "${declared}/etc/xdg";
        launcher = pkgs.writeShellApplication {
          name = "strata-fcitx5";
          text = ''
            export XDG_CONFIG_DIRS="${configDirs}''${XDG_CONFIG_DIRS:+:$XDG_CONFIG_DIRS}"
            exec ${config.i18n.inputMethod.package}/bin/fcitx5 "$@"
          '';
        };
      in
      {
        # strata.fcitx5.declaredDir・command の宣言 (hyprland の home も同じ module を読む)
        imports = [ ./_fcitx5/options.nix ];

        i18n.inputMethod = {
          enable = true;
          type = "fcitx5";
          fcitx5 = {
            inherit (s) addons;
            waylandFrontend = true;
            # settings は使わない (上の理由)。
          };
        };

        strata.fcitx5 = {
          declaredDir = "${configDirs}/fcitx5";
          # 起動は Hyprland の exec-once のまま (理由は _hyprland/home/config.nix)。
          # NixOS が設定した XDG_CONFIG_DIRS の前に足す。Hyprland の設定は $ を変数として読むので、小さな起動スクリプトにする。
          command = lib.getExe launcher;
        };

        # home-manager の i18n.inputMethod が作る unit は自動起動しない (二重に起動せず、switch で再起動もされない)。
        systemd.user.services.fcitx5-daemon.Install.WantedBy = lib.mkForce [ ];

        # GNOME のセッションでは起動しない (GNOME は OS の側の ibus + mozc で打つ。両方動くと入力方式が食い違う)。
        # Hyprland は autostart を読まず exec-once で起動する。GNOME 以外で XDG autostart を読むセッションのために置く。
        xdg.configFile."autostart/strata-fcitx5.desktop".text = ''
          [Desktop Entry]
          Type=Application
          Name=Fcitx 5
          Exec=${lib.getExe launcher}
          NotShowIn=GNOME;
          X-GNOME-AutoRestart=false
          NoDisplay=true
        '';

        # fcitx5-configtool は fcitx5-with-addons (home.packages に入る) が bin/fcitx5-config-qt として含むので、別に足さない
        # (足すと buildEnv で bin が衝突する)。
      };
  };
}
