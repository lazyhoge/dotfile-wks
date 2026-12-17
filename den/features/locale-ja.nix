# 機能 locale-ja (aspect strata.locale-ja)。今の module (features/locale-ja/) を包むだけ。aspect を includes に並べると有効になる (strata.localeJa.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.locale-ja = {
    nixos = {
      imports = [ ../../features/locale-ja/nixos.nix ];
      strata.localeJa.enable = true;
    };
  };
}
