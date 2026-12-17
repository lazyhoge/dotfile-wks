# 機械の flake (NixOS)。strata (公開の repo) の機能を、den でこの機械に並べる。
# この機械の名前・ユーザ・選ぶ機能は den/host.nix に書く。この flake.nix は、den の評価に strata を足すだけ (ふつうは触らない)。
# nixpkgs・home-manager・den・import-tree は strata の input をそのまま使う (lock を二重にしない)。
# 更新は `nix flake update strata`。この flake は公開しない。
#
# この flake は /etc/nixos に置く (`sudo nixos-rebuild switch` が引数なしで拾う。hardware-configuration.nix は
# nixos-generate-config が元からそこに置く)。ユーザの home は、各ユーザが templates.home でユーザの flake (~/.dotfile) を別に作る。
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
        # strata の機能・組 (namespace strata) の取り込みと、単独の home の既定
        inputs.strata.denModules.default
        # den/ に置いた module は、一覧に足さなくても読まれる
        (inputs.import-tree ./den)
      ];
      specialArgs = { inherit inputs; };
    }).config.flake;
}
