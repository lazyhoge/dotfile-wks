{ pkgs, ... }:
let
  shared = import ../shared/fonts.nix pkgs;
in
{
  fonts.fontconfig = {
    enable = true;
    inherit (shared) defaultFonts;
  };
  home.packages = shared.packages;
}
