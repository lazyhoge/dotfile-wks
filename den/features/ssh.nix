# 機能 ssh (aspect strata.ssh)。今の module (features/ssh/) を包むだけ。aspect を includes に並べると有効になる (strata.ssh.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.ssh = {
    homeManager = {
      imports = [ ../../features/ssh/home.nix ];
      strata.ssh.enable = true;
    };
  };
}
