# 層の間の約束の印 (/etc/strata/host.json) の nix-darwin 版。NixOS の分 (nixos/host.nix) と同じ約束 (den/_core/contract.nix)。
# nix-darwin に system.nixos.release は無いので、nixpkgs の版は system.nixpkgsRelease・system.nixpkgsVersion (nix-darwin の modules/system/version.nix) を使う。
{ config, lib, ... }:
let
  contract = import ../contract.nix;
  provided = lib.attrNames (lib.filterAttrs (_: v: v) config.strata.host.provides);
in
{
  imports = [ ../provides-option.nix ];

  config.environment.etc."strata/host.json".text = contract.mkStampText {
    features = provided;
    nixpkgs = {
      release = config.system.nixpkgsRelease;
      version = config.system.nixpkgsVersion;
    };
  };
}
