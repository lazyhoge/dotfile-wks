# 機能 shell (aspect strata.shell): シェル (zsh・fzf・eza・starship)。home の分はユーザの aspect が選ぶ。
{
  strata.shell.homeManager = {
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
