# 機能 secure-boot-shim (aspect strata.secure-boot-shim)。今の module (features/secure-boot-shim/) を包むだけ。
# lanzaboote の module は、今の nixosModules.secure-boot-shim と同じく、この flake の input から一緒に import する。
# aspect を includes に並べると有効になる (strata.secureBootShim.enable = true)。loaderDirs などの値は、機械の側が module の値として書く。
{ inputs, ... }:
{
  strata.secure-boot-shim = {
    nixos = {
      imports = [
        inputs.lanzaboote.nixosModules.lanzaboote
        ../../features/secure-boot-shim/nixos.nix
      ];
      strata.secureBootShim.enable = true;
    };
  };
}
