{
  config,
  lib,
  pkgs,
  ...
}:
let
  shared = import ../shared.nix;
  sessionEntry = import ../../../core/session-entry.nix pkgs shared;
in
{
  imports = [
    ../../../core/home/host.nix
    ./rofi
    ./waybar
    ./cursor.nix
    ./hyprland-environment.nix
    ./polkit.nix
    ./portal.nix
    ./session.nix
    ./theme.nix
    ./udiskie.nix
    ./mako.nix
    ./cliphist.nix
    ../../fcitx5/home.nix
    ./fcitx5.nix
    ./config.nix
  ];

  options.strata.hyprland.enable = lib.mkEnableOption "Hyprland のデスクトップ (waybar・rofi・mako・テーマなど。ブラウザ・端末・フォントは別の機能)";

  # Hyprland の設定 (キーバインド・環境変数) が名指しするアプリ。入れる部品は別 (strata.browser など) で、ここは起動する名前だけを決める
  options.strata.hyprland = {
    terminal = lib.mkOption {
      type = lib.types.str;
      default = "kitty";
      description = "Super+Q で開く端末のコマンド名と、環境変数 TERMINAL。";
    };
    browser = lib.mkOption {
      type = lib.types.str;
      default = "vivaldi";
      description = "Super+B で開くブラウザのコマンド名と、環境変数 BROWSER。";
    };
    fileManager = lib.mkOption {
      type = lib.types.str;
      default = "nautilus";
      description = "Super+F で開くファイラのコマンド名。";
    };
  };

  config = lib.mkIf config.strata.hyprland.enable {
    # ログイン画面の項目 (strata-hyprland) は、root でしか置けない。OS の側が用意する
    # (NixOS: strata.hyprland.enable。NixOS 以外: sudo strata-setup-host)。
    strata.host.requires = [ "hyprland" ];

    # NixOS 以外で、root が用意する手順 (strata-setup-host が流す。仕組みは名前を知らない)。
    # 起動役は中身を写す (store への symlink にしない。home の世代が消えても残るように)。
    # 項目の Exec は、置いた起動役の絶対パス
    strata.host.provisioners.hyprland = ''
      install -D -m 0755 ${sessionEntry.launcher}/libexec/${sessionEntry.launcherName} \
        "$libexec/${sessionEntry.launcherName}"
      install -d "$sessions"
      sed "s|@launcher@|$libexec/${sessionEntry.launcherName}|" ${sessionEntry.desktopTemplate} \
        > "$sessions/${sessionEntry.sessionName}.desktop"
      chmod 0644 "$sessions/${sessionEntry.sessionName}.desktop"
    '';

    # Hyprland 本体・portal (xdg-desktop-portal-hyprland) は home-manager が入れる。
    # ログイン画面の項目は版を持たず、home の現在の世代のこの Hyprland を起動する。上書きしても OS の側と食い違わないが、
    # portal・プラグインは同じ Hyprland の版に揃える (finalPackage・finalPortalPackage を使う)。
    # xdg.portal.enable もここで立つ (portal.nix は gtk を足すだけ)。
    wayland.windowManager.hyprland = {
      enable = true;
      systemd.enable = true;
      # 26.05 で既定が "lua" に変わった。home.stateVersion が 24.11 のうちは
      # 暗黙に "hyprlang" のままだが、その暗黙の分岐に設定の解釈を預けたくない。
      # config.nix の extraConfig は hyprlang で書いてあるので明示して固定する。
      configType = "hyprlang";
    };

    home.packages = with pkgs; [
      brightnessctl # screen brightness
      grimblast # screenshot
      hyprpicker # color picker
      pamixer # pulseaudio mixer
      playerctl # media player control
      awww # wallpaper (26.05 で swww から改名。バイナリ名も awww / awww-daemon)
      wev # key event watcher
      wf-recorder # screen recorder
      wl-clipboard # clipboard manager
      kitty
      networkmanagerapplet # nm-connection-editor (waybar の network から開く)
      nwg-displays # 画面の解像度・リフレッシュレート・配置の GUI (書き出し先は下の monitors.conf)
    ];

    # nwg-displays は Hyprland では ~/.config/hypr/monitors.conf を書き出すだけで、
    # 効かせるには Hyprland 側で source する必要がある (config.nix の Monitor 節)。
    # source 先が無いと Hyprland が設定エラーを出すので、空のファイルを用意しておく。
    # Nix の管理外の可変ファイルとして残す (GUI の結果を固定したくなったら
    # config.nix の monitor 行に移して、このファイルは空に戻す)。
    home.activation.hyprMonitorsConf = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p "${config.xdg.configHome}/hypr"
      [ -e "${config.xdg.configHome}/hypr/monitors.conf" ] || run touch "${config.xdg.configHome}/hypr/monitors.conf"
    '';
  };
}
