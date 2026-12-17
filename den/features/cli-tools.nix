# 機能 cli-tools (aspect strata.cli-tools)。今の module (features/cli-tools/) を包むだけ。aspect を includes に並べると有効になる (strata.cliTools.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.cli-tools = {
    nixos = {
      imports = [ ../../features/cli-tools/nixos.nix ];
      strata.cliTools.enable = true;
    };
  };
}
