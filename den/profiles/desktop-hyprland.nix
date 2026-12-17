# 組 desktop-hyprland (aspect strata.desktop-hyprland): Hyprland のデスクトップの home。今の profiles/home/desktop-hyprland.nix と同じ中身。
# 画面のアプリ (strata.desktop-apps) は組に入れず、ユーザの aspect が足す。
{ strata, ... }:
{
  strata.desktop-hyprland = {
    includes = [
      strata.hyprland
      # fcitx5 は Hyprland のセッション用 (GNOME のセッションは OS の側の ibus + mozc を使う)
      strata.fcitx5
      strata.fonts
      strata.wezterm
      strata.browser
    ];
    homeManager.programs.home-manager.enable = true; # home-manager自身でhome-managerを有効化
  };
}
