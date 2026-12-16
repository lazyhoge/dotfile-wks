# 層の間の約束の印 (/etc/strata/host.json)。この機械の OS の側が用意した機能の名前を並べる。
# home の側の適用の時点の検査 (features/host-os/home.nix) が読む。約束の正本は lib/host-contract.nix。
# 一覧は、約束に載る機能 (contract.features) のうち、この機械で有効なものから作る (手で二重に持たない)。
{ config, lib, ... }:
let
  contract = import ../../../lib/host-contract.nix;
  provided = lib.filter (f: lib.attrByPath [ "strata" f "enable" ] false config) contract.features;
in
{
  environment.etc."strata/host.json".text = contract.stampText provided;
}
