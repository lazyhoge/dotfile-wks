# 機能 shell (aspect strata.shell)。今の module (features/shell/) を包むだけ。aspect を includes に並べると有効になる (strata.shell.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.shell = {
    homeManager = {
      imports = [ ../../features/shell/home.nix ];
      strata.shell.enable = true;
    };
  };
}
