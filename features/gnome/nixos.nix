{ config, lib, ... }:
let
  cfg = config.strata.gnome;
in
{
  options.strata.gnome.enable = lib.mkEnableOption "GNOME デスクトップ環境 (GDM)";

  config = lib.mkIf cfg.enable {
    # gdm / gnome は 26.05 で services.xserver の下から外れた。
    # X11 に限らない (GDM も GNOME も Wayland で動く) ため、
    # services.displayManager / services.desktopManager 直下に移っている。
    services.xserver.enable = true;
    services.displayManager.gdm.enable = true;
    services.desktopManager.gnome.enable = true;
    programs.dconf.enable = true;

    # GNOME は i18n.inputMethod を ibus で mkDefault 有効にし、GTK_IM_MODULE=ibus などを全セッションに出す。
    # NixOS 側の fcitx5 が有効なときはそれが上書きしていたが、home-manager 側へ fcitx5 を移すと
    # ibus が残り、Hyprland の fcitx5 と食い違うので、NixOS 側の fcitx5 が無効のあいだは切る。
    i18n.inputMethod.enable = lib.mkIf (!config.strata.fcitx5.enable) false;
  };
}
