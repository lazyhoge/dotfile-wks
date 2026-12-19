# aspect strata.core: 仕組み (den/_core/)。約束 (strata.host.provides・requires・印・適用の時点の検査)・ログインの項目・
# strata.users・strata.hostOs・strata-setup-host を宣言して働かせる。機能の名前は知らない。
# OS の分 (nixos・darwin) は機械の aspect が、home の分はユーザの aspect が使う。組 (minimal・cli・desktop-hyprland) が includes に持つので、
# 組を並べれば仕組みも入る。組を使わず機能だけを並べるときは、機械・ユーザの aspect に strata.core も並べる。
{
  strata.core = {
    nixos = import ./_core/nixos;
    darwin = import ./_core/darwin;
    homeManager = import ./_core/home;
  };
}
