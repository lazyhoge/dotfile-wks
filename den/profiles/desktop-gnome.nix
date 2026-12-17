# 組 desktop-gnome (aspect strata.desktop-gnome): 標準のデスクトップ。今の profiles/nixos/desktop-gnome.nix と同じ中身。
{ lib, strata, ... }:
{
  strata.desktop-gnome = {
    includes = [
      strata.minimal
      strata.gnome
      strata.audio
      strata.fonts
      strata.locale-ja
      strata.network-manager
      strata.firefox
    ];
    # ログイン画面で最初に選ばれているセッション。Hyprland の項目を足した機械でも既定は GNOME のまま
    nixos.services.displayManager.defaultSession = lib.mkDefault "gnome";
  };
}
