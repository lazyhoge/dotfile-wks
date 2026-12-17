# 機能 desktop-apps (aspect strata.desktop-apps)。今の module (features/desktop-apps/) を包むだけ。aspect を includes に並べると有効になる (strata.desktopApps.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.desktop-apps = {
    homeManager = {
      imports = [ ../../features/desktop-apps/home.nix ];
      strata.desktopApps.enable = true;
    };
  };
}
