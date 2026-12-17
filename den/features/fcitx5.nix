# 機能 fcitx5 (aspect strata.fcitx5)。今の module (features/fcitx5/) を包むだけ。aspect を includes に並べると有効になる (strata.fcitx5.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.fcitx5 = {
    nixos = {
      imports = [ ../../features/fcitx5/nixos.nix ];
      strata.fcitx5.enable = true;
    };
    homeManager = {
      imports = [ ../../features/fcitx5/home.nix ];
      strata.fcitx5.enable = true;
    };
  };
}
