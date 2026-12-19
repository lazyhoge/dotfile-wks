# 自分の home。値を書き換えて、選ぶ機能を includes に並べる (README の「中身の選び方」)。
# 当てるのは `nix run .#switch`。home の出力名は `<ユーザ名>@<ホスト名>` (= `echo "$USER@$(hostname)"`) で、switch がそれを選ぶ。
{ den, strata, ... }:
let
  # 自分の値に書き換える (CHANGE-ME のままでは当てられない。git の名前とメールは下の homeManager の中)
  username = "CHANGE-ME"; # echo "$USER"
  hostName = "CHANGE-ME"; # `hostname` の出力そのまま (switch がこの名前の出力を探す。NixOS の networking.hostName と同じとは限らない)

  system = "x86_64-linux"; # 変えるなら
  home = "${username}@${hostName}";
in
{
  den.homes.${system}.${home} = { };

  # ユーザの aspect。選ぶ機能はここに 1 回だけ並べる (機械ごとの差は、下の `<ユーザ>@<機械>` の aspect に足す)。
  den.aspects.${username} = {
    includes = [
      # home.username・home.homeDirectory を決める (den の部品)
      den.batteries.define-user

      # 仕組み (約束の検査・strata.hostOs など)。組 (cli など) も持っているので、組を並べれば足りるが、書いておくと分かりやすい
      strata.core

      # 組 cli (shell・git・ssh・devtools。GUI の依存なし)
      strata.cli

      # 足し算で選ぶもの (README の「中身の選び方」。外すときは行ごと消す):
      # strata.desktop-hyprland # Hyprland のデスクトップ (hyprland・fcitx5・fonts・wezterm・browser)。
      #                         # ログイン画面の項目は OS の側が用意する (NixOS: 機械の flake の includes に strata.hyprland。Ubuntu: sudo strata-setup-host)
      # strata.desktop-apps     # 画面のアプリ (VS Code・drawio・remmina)
      #
      # 組から機能を 1 つ外すときは、この aspect の excludes に書く (例: excludes = [ strata.wezterm ];)
    ];

    homeManager =
      { config, ... }:
      {
        # 必須。この値を作った時点の home-manager の版。strata を更新しても黙って変わらない
        home.stateVersion = "26.05";

        # git の名前とメール (CHANGE-ME のままでは当てられない)
        programs.git.settings.user = {
          name = "CHANGE-ME";
          email = "CHANGE-ME";
        };

        # git の SSH 署名 (任意。鍵はその機械で ssh-keygen -t ed25519 して作る。README の「ssh と git の署名」):
        # strata.git.signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";

        # そのほかの追加の例 (ソフト・設定):
        # home.packages = [ pkgs.hello ];  # この関数の引数に pkgs を足す
      };
  };

  # この機械 (home) だけの差。strata.hostOs は、この home を当てる OS が NixOS なら nixos、Ubuntu など NixOS 以外の Linux なら genericLinux、macOS なら darwin (darwin は Hyprland など Linux だけの機能を選ばない)
  den.aspects.${home}.homeManager.strata.hostOs = "genericLinux";
}
