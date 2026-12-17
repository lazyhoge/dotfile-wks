# 機能 devtools (aspect strata.devtools)。今の module (features/devtools/) を包むだけ。aspect を includes に並べると有効になる (strata.devtools.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.devtools = {
    homeManager = {
      imports = [ ../../features/devtools/home.nix ];
      strata.devtools.enable = true;
    };
  };
}
