# aspect strata.core: 仕組み (core/)。約束 (strata.host.provides・requires・印・適用の時点の検査)・ログインの項目・
# strata.users・strata.hostOs・strata-setup-host は、今の module のまま働く。
# 機械の aspect とユーザの aspect の両方が並べる (OS の分は機械が、home の分はユーザが使う)。
{
  strata.core = {
    nixos.imports = [ ../core/nixos ];
    homeManager.imports = [ ../core/home ];
  };
}
