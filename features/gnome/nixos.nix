{ config, lib, ... }:
let
  cfg = config.lh.desktop.gnome;
in
{
  options.lh.desktop.gnome.enable = lib.mkEnableOption "GNOME デスクトップ環境 (GDM)";

  config = lib.mkIf cfg.enable {
    # gdm / gnome は 26.05 で services.xserver の下から外れた。
    # X11 に限らない (GDM も GNOME も Wayland で動く) ため、
    # services.displayManager / services.desktopManager 直下に移っている。
    services.xserver.enable = true;
    services.displayManager.gdm.enable = true;
    services.desktopManager.gnome.enable = true;
    programs.dconf.enable = true;
  };
}
