{
  config,
  lib,
  pkgs,
  ...
}:

{
  config = lib.mkIf config.strata.hyprland.enable {
    # Hyprland セッションでは org.freedesktop.portal.Settings が生えていなかった。
    # これが無いと Firefox / Electron 系は
    # org.freedesktop.appearance color-scheme を問い合わせられず、
    # dconf をいくら暗くしてもライト表示のままになる。
    # 原因は 2 つあり、両方潰さないと Settings は現れない。
    #
    # 1. バックエンドの候補に gtk が入らない
    #    home-manager の xdg.portal は extraPortals を
    #    ~/.nix-profile/share/xdg-desktop-portal/portals にまとめ、そこを
    #    NIX_XDG_DESKTOP_PORTAL_DIR として xdg-desktop-portal.service に渡す。
    #    この変数は NixOS 側が指す /run/current-system/sw/share/... を上書きするので、
    #    hm の hyprland モジュールが入れる hyprland.portal しか見えなくなり、
    #    システム側に居る gtk.portal (GNOME が連れてくる) は候補から落ちる。
    #    実際 xdg-desktop-portal は "Requested gtk.portal is unrecognized" を吐いていた。
    #
    # 2. どのバックエンドを使うかの設定が読まれない
    #    hyprland パッケージ同梱の hyprland-portals.conf は configPackages 経由で
    #    プロファイルの share/ に置かれるだけで、xdg-desktop-portal の設定探索先
    #    (XDG_CONFIG_HOME → XDG_CONFIG_DIRS → 自身の datadir) には入らない。
    #    xdg.portal.config は ~/.config/xdg-desktop-portal/ に直接書き出すので届く。
    #    ファイル名の hyprland- は XDG_CURRENT_DESKTOP (=Hyprland) 由来。
    #
    # default は先頭から順に「その interface を実装しているか」で選ばれる。
    # Screenshot / ScreenCast / GlobalShortcuts は hyprland が取り、
    # hyprland が実装しない Settings や FileChooser が gtk に落ちる。
    #
    # xdg.portal.enable は wayland.windowManager.hyprland が立てるので触らない。
    xdg.portal = {
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      config.hyprland.default = [
        "hyprland"
        "gtk"
      ];
    };

    # NixOS 以外 (Ubuntu など) では、portal の窓口 (xdg-desktop-portal) も裏方も、Nix のものが使われない。
    # Ubuntu の窓口は NIX_XDG_DESKTOP_PORTAL_DIR を読まない (これは nixpkgs が窓口に当てている修正) ので、
    # 上の xdg.portal の置き場を見ず、Hyprland の裏方を見つけられない (画面共有などが動かない)。
    # systemd もユーザの profile (~/.nix-profile) の unit を探さない。
    # systemd.user.packages は、パッケージの unit を ~/.local/share/systemd/user に置く。
    # ここは /usr/lib/systemd/user より先に読まれるので、窓口と裏方が Nix のものに替わる。
    # NixOS でも同じ形で害は無い (同じ版の unit が先に見つかるだけ)。
    systemd.user.packages = [
      pkgs.xdg-desktop-portal
      config.wayland.windowManager.hyprland.finalPortalPackage
      pkgs.xdg-desktop-portal-gtk
    ];

    # ポータルは起動したときのアプリの一覧を持ち続け、switch で足したアプリを知らない。
    # GIO は applications/ を inotify で見張るが、見張るのは ~/.nix-profile を辿った先の
    # 古い世代のディレクトリなので、プロファイルが切り替わっても気づかないのだと思う (推測)。
    # 実際、ブラウザが URL スキームのハンドラを開こうとすると (OpenURI を経由する)、
    # portal-gtk が「利用可能なアプリなし」の選択画面を出すことがあった。
    # MIME・URL の対応表が変わった switch のときだけ再起動する。再起動すると画面共有が
    # 切れるので、毎回はやらない。
    home.activation.restartPortalOnMimeChange = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      cache=home-path/share/applications/mimeinfo.cache
      if [ -n "''${oldGenPath:-}" ] && ! ${pkgs.diffutils}/bin/cmp -s "$oldGenPath/$cache" "$newGenPath/$cache"; then
        verboseEcho "MIME の対応表が変わったので、ポータルにアプリの一覧を読み直させる"
        run ${pkgs.systemd}/bin/systemctl --user try-restart xdg-desktop-portal-gtk.service xdg-desktop-portal.service
      fi
    '';
  };
}
