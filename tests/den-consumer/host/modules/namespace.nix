# 使う側だけの私的な機能の namespace mine を作る (features/)。
# strata の namespace は、flake.nix の inputs.strata.denModules.default が取り込む (module の引数 strata で読める)。
{ inputs, ... }:
{
  imports = [ (inputs.den.namespace "mine" false) ];
}
