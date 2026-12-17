# 機能 git (aspect strata.git)。今の module (features/git/) を包むだけ。aspect を includes に並べると有効になる (strata.git.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.git = {
    homeManager = {
      imports = [ ../../features/git/home.nix ];
      strata.git.enable = true;
    };
  };
}
