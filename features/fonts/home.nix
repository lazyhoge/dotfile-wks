{ pkgs, ... }:
let
  shared = import ./shared.nix pkgs;
in
{
  fonts.fontconfig = {
    enable = true;
    inherit (shared) defaultFonts;
  };
  home.packages = shared.packages;
}
