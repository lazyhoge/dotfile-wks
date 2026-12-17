# 組 minimal (aspect strata.minimal): CLI だけで足りる機械。仕組みと、最小の機能を並べるだけ。
{ strata, ... }:
{
  strata.minimal.includes = [
    strata.core
    strata.nix-defaults
    strata.cli-tools
  ];
}
