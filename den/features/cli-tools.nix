# 機能 cli-tools (aspect strata.cli-tools): 全員が使う最小の道具 (git とエディタの vim)。
# home-manager を持たない人も、ログインした直後から使える。OS の分は機械の aspect が選ぶ。
{
  strata.cli-tools.nixos = {
    programs.git.enable = true;
    programs.vim.enable = true;
  };
}
