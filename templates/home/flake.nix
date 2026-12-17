# ユーザの flake (home-manager だけ。NixOS でも Ubuntu などでも同じ)。strata (公開の repo) を読み、自分の名前と追加だけを持つ。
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
    inputs.strata.lib.mkHome {
      self = inputs.self;

      # 自分の値に書き換える (CHANGE-ME のままでは当てられない。git の名前とメールは下の modules の中)
      username = "CHANGE-ME";

      # 必須。この値を作った時点の home-manager の版。strata を更新しても黙って変わらない
      stateVersion = "26.05";

      # homeDirectory = "/home/${username}"; # 既定
      # system = "x86_64-linux";   # 既定。変えるなら

      # 中身 (部品・組・自分の追加)。mkHome が自分で読むのは仕組み (core) だけなので、何も渡さないと strata の部品が無い home になる。
      # 標準の組 (profile-workstation) を載せ、git の名前とメール (CHANGE-ME のままでは当てられない) を書く。
      # 追加の例 (ソフト・設定・機能を切る行):
      #   modules = [
      #     ({ pkgs, ... }: { home.packages = [ pkgs.hello ]; })
      #     { strata.hyprland.enable = false; }
      #     inputs.private.homeModules.default
      #   ];
      modules = [
        inputs.strata.homeModules.profile-workstation
        {
          programs.git.settings.user = {
            name = "CHANGE-ME";
            email = "CHANGE-ME";
          };
        }
      ];
    };
}
