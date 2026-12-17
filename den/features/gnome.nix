# 機能 gnome (aspect strata.gnome)。今の module (features/gnome/) を包むだけ。aspect を includes に並べると有効になる (strata.gnome.enable = true)。
# OS の分 (nixos) は機械の aspect が選ぶ。
{
  strata.gnome = {
    nixos = {
      imports = [
        ../../features/gnome/nixos.nix
        # gnome は strata.fcitx5.enable を読む (OS の側の fcitx5 が有効なら入力方式を譲る) ので、option の宣言だけ読む。有効にはしない
        ../../features/fcitx5/nixos.nix
      ];
      strata.gnome.enable = true;
    };
  };
}
