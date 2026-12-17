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
      # 組 cli (shell・git・ssh・devtools。GUI の依存なし) を載せ、git の名前とメール (CHANGE-ME のままでは当てられない) を書く。
      # 足し算で選ぶもの (README の「中身の選び方」):
      #   inputs.strata.homeModules.desktop-hyprland   # Hyprland のデスクトップ (hyprland・fcitx5・fonts・wezterm・browser)。
      #                                                # ログイン画面の項目は OS の側が用意する (NixOS: 機械の flake の strata.hyprland.enable。Ubuntu: sudo strata-setup-host)
      #   { strata.desktopApps.enable = true; }        # 画面のアプリ (VS Code・drawio・remmina)
      #   ({ config, ... }: { strata.git.signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub"; })  # git の SSH 署名 (鍵はその機械で ssh-keygen -t ed25519 して作る)
      # そのほかの追加の例 (ソフト・設定・機能を切る行):
      #   modules = [
      #     ({ pkgs, ... }: { home.packages = [ pkgs.hello ]; })
      #     { strata.hyprland.enable = false; }
      #     inputs.private.homeModules.default
      #   ];
      modules = [
        inputs.strata.homeModules.cli
        {
          programs.git.settings.user = {
            name = "CHANGE-ME";
            email = "CHANGE-ME";
          };
        }
      ];
    };
}
