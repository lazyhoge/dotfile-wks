# 機能 hyprland (aspect strata.hyprland)。今の module (features/hyprland/) を包むだけ。aspect を includes に並べると有効になる (strata.hyprland.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.hyprland = {
    nixos = {
      imports = [ ../../features/hyprland/nixos.nix ];
      strata.hyprland.enable = true;
    };
    homeManager = {
      imports = [
        ../../features/hyprland/home
        # home の hyprland は strata.fcitx5.declaredDir を読む (fcitx5 の設定の照合) ので、option の宣言だけ読む。有効にはしない
        ../../features/fcitx5/home.nix
      ];
      strata.hyprland.enable = true;
    };
  };
}
