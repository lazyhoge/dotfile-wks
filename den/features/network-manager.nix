# 機能 network-manager (aspect strata.network-manager)。今の module (features/network-manager/) を包むだけ。aspect を includes に並べると有効になる (strata.networkManager.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.network-manager = {
    nixos = {
      imports = [ ../../features/network-manager/nixos.nix ];
      strata.networkManager.enable = true;
    };
  };
}
