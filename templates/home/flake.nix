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

      # 3つの値を自分のものに書き換える (CHANGE-ME のままでは当てられない)
      username = "CHANGE-ME";
      git = {
        name = "CHANGE-ME";
        email = "CHANGE-ME";
      };

      # 必須。この値を作った時点の home-manager の版。strata を更新しても黙って変わらない
      stateVersion = "26.05";

      # profile = "workstation";   # 既定。null なら役割なし (modules で部品を自分で選ぶ)
      # homeDirectory = "/home/${username}"; # 既定
      # system = "x86_64-linux";   # 既定。変えるなら

      # 自分の追加 (ソフト・設定・機能を切る行)。例:
      #   modules = [
      #     ({ pkgs, ... }: { home.packages = [ pkgs.hello ]; })
      #     { strata.hyprland.enable = false; }
      #     inputs.private.homeModules.default
      #   ];
      modules = [ ];
    };
}
