# ユーザの flake (home-manager だけ。NixOS でも Ubuntu などでも同じ)。strata (公開の repo) の機能を、den で自分の home に並べる。
# 自分の値と選ぶ機能は den/home.nix に書く。この flake.nix は、den の評価に strata を足すだけ (ふつうは触らない)。
# nixpkgs・home-manager・den・import-tree は strata の input をそのまま使う (lock を二重にしない)。
# 更新は `nix flake update strata`。この flake は公開しない。
{
  inputs = {
    strata.url = "github:lazyhoge/strata";
    nixpkgs.follows = "strata/nixpkgs";
    home-manager.follows = "strata/home-manager";
    den.follows = "strata/den";
    import-tree.follows = "strata/import-tree";

    # 非公開の input を足すときの例 (自分の設定を別の repo に置く場合):
    # private.url = "git+ssh://git@example.invalid/me/private-config";
    # private.inputs.nixpkgs.follows = "strata/nixpkgs";
  };

  outputs =
    inputs:
    (inputs.nixpkgs.lib.evalModules {
      modules = [
        inputs.den.flakeModule
        # strata の機能・組 (namespace strata) の取り込みと、単独の home の既定と、`nix run .#switch`
        inputs.strata.denModules.default
        # den/ に置いた module は、一覧に足さなくても読まれる
        (inputs.import-tree ./den)
      ];
      specialArgs = { inherit inputs; };
    }).config.flake;
}
