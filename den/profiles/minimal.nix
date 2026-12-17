# 組 minimal (aspect strata.minimal): CLI だけで足りる機械。今の profiles/nixos/minimal.nix が有効にしている機能を並べるだけ。
{ strata, ... }:
{
  strata.minimal.includes = [
    strata.nix-defaults
    strata.cli-tools
  ];
}
