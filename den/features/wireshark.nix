# 機能 wireshark (aspect strata.wireshark)。今の module (features/wireshark/) を包むだけ。aspect を includes に並べると有効になる (strata.wireshark.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.wireshark = {
    nixos = {
      imports = [ ../../features/wireshark/nixos.nix ];
      strata.wireshark.enable = true;
    };
  };
}
