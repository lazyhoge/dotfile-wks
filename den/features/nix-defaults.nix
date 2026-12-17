# 機能 nix-defaults (aspect strata.nix-defaults)。今の module (features/nix-defaults/) を包むだけ。aspect を includes に並べると有効になる (strata.nixDefaults.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.nix-defaults = {
    nixos = {
      imports = [ ../../features/nix-defaults/nixos.nix ];
      strata.nixDefaults.enable = true;
    };
  };
}
