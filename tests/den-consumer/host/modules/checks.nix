# strata の作法の道具 (形の検査・届き方の検査・ひな形) を、自分の namespace mine に使う。
# 検査は nix flake check で走り、ひな形は nix run .#new-feature -- <名前> --nixos で features/ に作る。
{ inputs, config, ... }:
let
  system = "x86_64-linux";
  tools = inputs.strata.lib.denTools {
    pkgs = inputs.nixpkgs.legacyPackages.${system};
    den = config.den;
    namespace = "mine";
    root = ./.; # この modules/ の下の features/・profiles/ を見る
    rootDir = "modules"; # ひな形を作る場所 (実行時の、repo の根からの相対 path)
    basePackages = inputs.strata.lib.denBasePackages; # 一覧から土台の分を除く
  };
in
{
  flake.checks.${system} = tools.checks;
  flake.apps.${system} = tools.apps;
}
