# 層の間の約束の印 (/etc/strata/host.json)。この機械の OS の側が用意した機能の名前を並べる。
# home の側の適用の時点の検査 (den/_core/home/host-os.nix) が読む。約束の正本は den/_core/contract.nix。
#
# 機能は自分で名乗る: 中身 (features や外の repo のモジュール) が `strata.host.provides.<名前> = true;` を足す。
# 印の features は、true のものの名前 (名前の順)。仕組みは機能の名前を知らない。
{ config, lib, ... }:
let
  contract = import ../contract.nix;
  provided = lib.attrNames (lib.filterAttrs (_: v: v) config.strata.host.provides);
in
{
  options.strata.host.provides = lib.mkOption {
    type = lib.types.attrsOf lib.types.bool;
    default = { };
    example = {
      my-desktop = true;
    };
    description = ''
      この機械の OS の側が用意した機能 (home の側が `strata.host.requires` で頼れるもの)。
      中身が自分で `strata.host.provides.<名前> = true;` と名乗る。true のものの名前が印に載る。
    '';
  };

  # 印の版 2: この OS の nixpkgs の版 (release と version) を載せる。home を当てるとき、release が離れていたら知らせる (den/_core/contract.nix)
  config.environment.etc."strata/host.json".text = contract.mkStampText {
    features = provided;
    nixpkgs = {
      release = config.system.nixos.release;
      version = config.system.nixos.version;
    };
  };
}
