# 機械ごとの flake。strata (公開の repo) を読み、この機械の名前・hardware・追加のモジュールだけを持つ。
# nixpkgs・home-manager は strata の input をそのまま使う (lock を二重にしない)。
# 更新は `nix flake update strata`。この flake は公開しない。
{
  inputs = {
    strata.url = "github:lazyhoge/strata";

    # 非公開の input を足すときの例 (自分の設定を別の repo に置く場合):
    # private.url = "git+ssh://git@example.invalid/me/private-config";
    # private.inputs.nixpkgs.follows = "strata/nixpkgs";
  };

  outputs =
    inputs:
    inputs.strata.lib.mkMachine {
      self = inputs.self;

      # 4つの値を自分のものに書き換える (CHANGE-ME のままでは当てられない)
      username = "CHANGE-ME";
      hostname = "CHANGE-ME"; # nixosConfigurations の名前。`nixos-rebuild --flake .#<hostname>` で選ぶ
      git = {
        name = "CHANGE-ME";
        email = "CHANGE-ME";
      };

      # /etc/nixos/hardware-configuration.nix の写し (NixOS の機械だけ。home-manager だけなら使われない)
      hardware = ./hardware-configuration.nix;

      # system = "x86_64-linux"; # 既定。変えるなら

      # 追加のモジュール (この機械だけの設定、非公開の設定)。例:
      #   nixosModules = [
      #     { services.openssh.enable = true; }
      #     inputs.private.nixosModules.default
      #   ];
      #   homeModules = [
      #     { programs.git.settings.user.signingKey = "..."; }
      #     inputs.private.homeModules.default
      #   ];
      nixosModules = [ ];
      homeModules = [ ];
    };
}
