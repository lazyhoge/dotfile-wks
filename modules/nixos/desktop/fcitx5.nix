{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lh.desktop.fcitx5;
  shared = import ../../shared/fcitx5-settings.nix pkgs;
in
{
  options.lh.desktop.fcitx5.enable = lib.mkEnableOption "fcitx5 + mozc の日本語入力";

  # home-manager 側 (homeModules.fcitx5, lh.fcitx5.enable) と、どちらか一方だけを有効にする。
  config = lib.mkIf cfg.enable {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        inherit (shared) addons;
        waylandFrontend = true;
        settings.inputMethod = shared.inputMethod;
      };
    };

    environment.systemPackages = [ pkgs.kdePackages.fcitx5-configtool ];
  };
}
