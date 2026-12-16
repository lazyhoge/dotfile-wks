{
  config,
  lib,
  pkgs,
  ...
}:

{
  config = lib.mkIf config.strata.hyprland.enable {
    # ダークテーマの源は GSettings (org.gnome.desktop.interface) 1 か所に寄せる。
    # NixOS 側で programs.dconf.enable = true (features/gnome/nixos.nix)。
    #
    # - color-scheme は libadwaita / GTK4 が直接読む。加えて portal.nix で使える
    #   ようにした xdg-desktop-portal-gtk がこの値を
    #   org.freedesktop.appearance color-scheme (0=無指定 1=dark 2=light) に
    #   翻訳して公開するので、Firefox・Electron 系もこれに追従する。
    # - gtk-theme は GTK3 用。GTK3 は color-scheme を見ないので、暗い配色を持つ
    #   テーマ名を明示する必要がある。Wayland の GTK は settings.ini より
    #   GSettings を優先するため、cursor.nix と同じくここで押さえれば足り、
    #   gtk.enable (settings.ini を書き出す本体) は有効にしない。
    #
    # GNOME でログインしても同じ dconf を読むのでそちらも暗くなる。
    # cursor.nix のカーソルテーマと同様、見た目が揃うだけで portal やセッション
    # 判定には影響しないため意図的に許容する。
    dconf.settings."org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      gtk-theme = "Adwaita-dark";
    };

    # GTK3 の Adwaita-dark は gtk3 本体には無く gnome-themes-extra が持つ。
    # 今は GNOME を有効にしている副作用でシステム側にも入っているが、
    # Hyprland 単独構成にしてもテーマ名が解決できるよう明示的に入れる。
    home.packages = [ pkgs.gnome-themes-extra ];

    # Qt アプリ (vlc, wpsoffice) は GSettings も portal も見ないので別口で指定する。
    # platformTheme = adwaita は QAdwaitaDecorations で、Wayland の
    # クライアントサイド装飾を GNOME 風に揃えるだけ。配色は style 側が決める。
    # qgnomeplatform を使う "gnome" は upstream が更新を止めているので選ばない。
    qt = {
      enable = true;
      platformTheme.name = "adwaita";
      style.name = "adwaita-dark";
    };
  };
}
