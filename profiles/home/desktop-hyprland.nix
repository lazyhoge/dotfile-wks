# 組 desktop-hyprland (home-manager): Hyprland のデスクトップ。homeModules.desktop-hyprland として出る。
# 部品 (homeModules.default) を読み、有効にする部品を並べるだけ。画面のアプリ (strata.desktopApps) は組に入れず、利用者が足す。
# ログイン画面の項目は OS の側が用意する (NixOS: strata.hyprland.enable。NixOS 以外: sudo strata-setup-host)。
{ lib, ... }:
{
  strata = {
    hyprland.enable = lib.mkDefault true;
    # fcitx5 は Hyprland のセッション用 (GNOME のセッションは OS の側の ibus + mozc を使う)。
    fcitx5.enable = lib.mkDefault true;
    fonts.enable = lib.mkDefault true;
    wezterm.enable = lib.mkDefault true;
    browser.enable = lib.mkDefault true;
  };

  programs.home-manager.enable = true; # home-manager自身でhome-managerを有効化
}
