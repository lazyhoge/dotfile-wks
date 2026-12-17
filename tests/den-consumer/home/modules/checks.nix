# strata の作法の道具 (形の検査・届き方の検査・ひな形) を、自分の namespace mine に使う。
# 届き方の一覧 (docs/den-reach.md) も持つ。作り直しは nix run .#gen-den-reach。
{ inputs, config, ... }:
let
  system = "x86_64-linux";
  tools = inputs.strata.lib.denTools {
    pkgs = inputs.nixpkgs.legacyPackages.${system};
    den = config.den;
    namespace = "mine";
    root = ./.;
    rootDir = "modules";
    basePackages = inputs.strata.lib.denBasePackages; # 一覧から土台の分を除く
    homes = config.flake.homeConfigurations;
    reachDoc = ../docs/den-reach.md;
  };
in
{
  flake.checks.${system} = tools.checks;
  flake.apps.${system} = tools.apps;
}
