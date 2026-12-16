# home の機能が、OS の側に用意を求める機能の名前 (内部の option)。
# home の機能は、OS の側の用意が要るとき (root でしか用意できないもの) だけ、自分の名前をここに足す。
# 読む側: 適用の時点の検査 (host-os/home.nix)・NixOS 以外の設定コマンド (host-os/setup-host.nix)・
# mkHost の評価の時点の検査 (lib/default.nix)。約束の正本は lib/host-contract.nix。
{ lib, ... }:
{
  options.strata.hostRequirements = lib.mkOption {
    type = lib.types.listOf (lib.types.enum (import ../../lib/host-contract.nix).features);
    default = [ ];
    internal = true;
    description = "この home が OS の側に用意を求める機能の名前 (各機能が自分で足す)";
  };
}
