# 機能 firefox (aspect strata.firefox)。今の module (features/firefox/) を包むだけ。aspect を includes に並べると有効になる (strata.firefox.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.firefox = {
    nixos = {
      imports = [ ../../features/firefox/nixos.nix ];
      strata.firefox.enable = true;
    };
  };
}
