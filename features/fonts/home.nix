{
  config,
  lib,
  pkgs,
  ...
}:
let
  shared = import ./shared.nix pkgs;
in
{
  options.strata.fonts.enable = lib.mkEnableOption "home-manager 側のフォントと fontconfig";

  config = lib.mkIf config.strata.fonts.enable {
    fonts.fontconfig = {
      enable = true;
      inherit (shared) defaultFonts;
    };
    home.packages = shared.packages;
  };
}
