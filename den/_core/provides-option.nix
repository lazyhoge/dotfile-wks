# strata.host.provides の宣言 (OS の側の口。NixOS (nixos/host.nix) と nix-darwin (darwin/host.nix) が同じものを imports する)。
{ lib, ... }:
{
  options.strata.host.provides = lib.mkOption {
    type = lib.types.attrsOf lib.types.bool;
    default = { };
    example = {
      my-desktop = true;
    };
    description = ''
      この機械の OS の側が用意した機能 (home の側が `strata.host.requires` で頼れるもの)。
      中身が自分で `strata.host.provides.<名前> = true;` と名乗る。true のものの名前が印に載る。
    '';
  };
}
