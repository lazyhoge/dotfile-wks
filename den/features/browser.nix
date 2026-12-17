# 機能 browser (aspect strata.browser)。今の module (features/browser/) を包むだけ。aspect を includes に並べると有効になる (strata.browser.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.browser = {
    homeManager = {
      imports = [ ../../features/browser/home.nix ];
      strata.browser.enable = true;
    };
  };
}
