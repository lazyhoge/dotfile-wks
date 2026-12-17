# 機能 fonts (aspect strata.fonts)。今の module (features/fonts/) を包むだけ。aspect を includes に並べると有効になる (strata.fonts.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.fonts = {
    nixos = {
      imports = [ ../../features/fonts/nixos.nix ];
      strata.fonts.enable = true;
    };
    homeManager = {
      imports = [ ../../features/fonts/home.nix ];
      strata.fonts.enable = true;
    };
  };
}
