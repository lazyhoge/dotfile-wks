# 全員が使う最小の道具: git とエディタ (vim)。home-manager を持たない人も、ログインした直後から使える。
{ config, lib, ... }:
{
  options.strata.cliTools.enable = lib.mkEnableOption "git とエディタ (vim)";

  config = lib.mkIf config.strata.cliTools.enable {
    programs.git.enable = true;
    programs.vim.enable = true;
  };
}
