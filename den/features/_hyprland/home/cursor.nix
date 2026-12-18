{
  config,
  lib,
  pkgs,
  ...
}:

let
  cursorPackage = pkgs.nordzy-cursor-theme;
in
{
  config = {
    # Wayland ではカーソル画像をセットするのはクライアント自身。config.nix の
    # `hyprctl setcursor` はコンポジタが描く分にしか効かないので、それだけだと
    # GTK/Qt クライアント (waybar など) はテーマ名を解決できず、
    # libwayland-cursor の組み込みフォールバックカーソルを出してしまう。
    #
    # home.pointerCursor が
    #   - ~/.icons/default/index.theme と ~/.local/share/icons/<name>
    #   - XCURSOR_THEME / XCURSOR_SIZE / XCURSOR_PATH
    # をまとめて生やすので、クライアント側もコンポジタと同じテーマを引く。
    #
    # ただし gtk.enable = true は home.pointerCursor 単体では効かない。
    # これは gtk.cursorTheme を埋めるだけのオプションで、settings.ini を
    # 書き出す gtk モジュール本体 (トップレベルの gtk.enable) を有効に
    # していないため、実際には ~/.config/gtk-3.0/settings.ini が生成されない。
    # GTK 側は下の dconf.settings で直接押さえる。
    #
    # hyprland-environment.nix の「GNOME セッションへ変数を漏らさない」方針との
    # 関係: XCURSOR_THEME は hm-session-vars.sh 経由で GNOME 側にも効くので、
    # GNOME でログインしてもカーソルは Nordzy になる。見た目が揃うだけで
    # portal やセッション判定には影響しないため、意図的に許容する。
    home.pointerCursor = {
      name = "Nordzy-cursors";
      package = cursorPackage;
      size = config.strata.hyprland.cursorSize;
      gtk.enable = true;
      x11.enable = true;
    };

    # Nordzy は XCursor 版 (Nordzy-cursors) と hyprcursor 版
    # (Nordzy-hyprcursors) を同じパッケージに同梱している。前者だけだと
    # Hyprland は hyprcursor の読み込みに失敗して XCursor にフォールバックし、
    # 拡大時にビットマップ由来のジャギーが出る。
    #
    # home.pointerCursor は name で指定した 1 テーマしか ~/.icons と
    # ~/.local/share/icons に複製しないので、hyprcursor 版は別途リンクする。
    # libhyprcursor の探索先は ~/.local/share/icons, ~/.icons, /usr/share/icons と
    # XDG_DATA_DIRS。前者に直接置けば XDG_DATA_DIRS の中身に依存せずに済む。
    home.file.".local/share/icons/Nordzy-hyprcursors".source =
      "${cursorPackage}/share/icons/Nordzy-hyprcursors";

    # Wayland 上の GTK アプリは XCURSOR_THEME より GSettings の
    # org.gnome.desktop.interface cursor-theme を優先する。ここには
    # 'Adwaita' が明示値として残っていて (Hyprland の
    # cursor:sync_gsettings_theme が過去の setcursor で書いたものと思われる)、
    # 放置すると waybar などだけ Adwaita のままになる。
    # NixOS 側で programs.dconf.enable = true (den/features/gnome.nix)。
    dconf.settings."org/gnome/desktop/interface" = {
      cursor-theme = "Nordzy-cursors";
      cursor-size = config.strata.hyprland.cursorSize;
    };
  };
}
