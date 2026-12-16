{ config, lib, ... }:
{
  options.strata.shell.enable = lib.mkEnableOption "シェル (zsh・fzf・eza・starship)";

  config = lib.mkIf config.strata.shell.enable {
    programs.zsh = {
      enable = true;
      # 過去に打ったコマンドを薄く先回りして出す
      autosuggestion.enable = true;
      # 打っている途中のコマンドに色を付ける
      syntaxHighlighting.enable = true;
      # 途中まで打って ↑↓ で、その文字列を含む履歴だけをたどる
      historySubstringSearch.enable = true;
    };

    # Ctrl-R で履歴、Ctrl-T でファイル、Alt-C でディレクトリをあいまい検索する
    programs.fzf.enable = true;

    # ls などを eza の別名にする (アイコン付き、git の状態も出す)
    programs.eza = {
      enable = true;
      icons = "auto";
      git = true;
    };

    programs.starship = {
      enable = true;
      settings = {
        add_newline = false;
        aws.disabled = true;
        gcloud.disabled = true;
        line_break.disabled = true;
      };
    };
  };
}
