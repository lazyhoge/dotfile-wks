# 使う側の見本 (ユーザの flake。den で組む単独の home-manager。将来のひな形の下書き)。
# strata (公開の repo) を input に取り、den の namespace strata の aspect をユーザの aspect に並べる。
# 名前・git の値は評価の試験と見本のための仮の値 (実在の名前・個人の値は入れない)。
# 検査は tests/den-consumer/check.sh (strata にはこの作業ツリーを --override-input で渡す)。
{
  inputs = {
    strata.url = "github:lazyhoge/strata";
    nixpkgs.follows = "strata/nixpkgs";
    home-manager.follows = "strata/home-manager";
    den.follows = "strata/den";
    import-tree.follows = "strata/import-tree";
  };

  outputs =
    inputs:
    (inputs.nixpkgs.lib.evalModules {
      modules = [
        inputs.den.flakeModule
        # namespace strata の取り込み・単独の home の既定・nix run .#switch (strata が出す den の module)
        inputs.strata.denModules.default
        (inputs.import-tree ./modules)
      ];
      specialArgs = { inherit inputs; };
    }).config.flake;
}
