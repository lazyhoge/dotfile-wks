# 使う側の見本 (機械の flake。den で組む。将来のひな形の下書き)。
# strata (公開の repo) を input に取り、den の namespace strata の aspect を機械の aspect に並べる。
# 名前・hardware は評価の試験と見本のための仮の値 (実在の名前・個人の値は入れない)。
# nixpkgs・home-manager・den・import-tree は strata の input をそのまま使う (lock を二重にしない)。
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
        # modules/ に置いたものは、一覧に足さなくても読まれる
        (inputs.import-tree ./modules)
      ];
      specialArgs = { inherit inputs; };
    }).config.flake;
}
