# 機能 wezterm (aspect strata.wezterm)。今の module (features/wezterm/) を包むだけ。aspect を includes に並べると有効になる (strata.wezterm.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.wezterm = {
    homeManager = {
      imports = [ ../../features/wezterm/home.nix ];
      strata.wezterm.enable = true;
    };
  };
}
