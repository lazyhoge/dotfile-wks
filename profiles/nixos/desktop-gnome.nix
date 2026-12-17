# 組 desktop-gnome (NixOS): 標準のデスクトップ。nixosModules.desktop-gnome として出る。
# minimal に GNOME・音・フォント・日本語のロケールと入力 (ibus + mozc)・NetworkManager・Firefox を足す。
# home-manager を持たない人も、ログインした直後に「ウェブを見る・日本語を打つ・端末を開く・git で取ってくる・テキストを編集する」ができる。
# Hyprland のログイン項目・wireshark・Secure Boot の shim は組に入れない。利用者が足し算で選ぶ (strata.hyprland.enable など)。
{ lib, ... }:
{
  imports = [ ./minimal.nix ];

  strata = {
    gnome.enable = lib.mkDefault true;
    audio.enable = lib.mkDefault true;
    fonts.enable = lib.mkDefault true;
    localeJa.enable = lib.mkDefault true;
    networkManager.enable = lib.mkDefault true;
    firefox.enable = lib.mkDefault true;
  };

  # ログイン画面で最初に選ばれているセッション (GDM は利用者が最後に選んだものを覚える)。
  # Hyprland の項目を足した機械でも、既定は GNOME のまま。Hyprland を既定にするなら、機械の flake で上書きする。
  services.displayManager.defaultSession = lib.mkDefault "gnome";
}
