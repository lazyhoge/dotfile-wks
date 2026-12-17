# NetworkManager と、strata.users のユーザを networkmanager グループへ。
{ config, lib, ... }:
let
  cfg = config.strata.networkManager;
in
{
  # strata.users (仕組み) を読む。単独で import されても足りるように読む
  imports = [ ../../core/nixos/users.nix ];

  options.strata.networkManager.enable = lib.mkEnableOption "NetworkManager と、strata.users のユーザの networkmanager グループ";

  config = lib.mkIf cfg.enable {
    networking.networkmanager.enable = lib.mkDefault true;

    users.users = lib.mapAttrs (_: _: {
      extraGroups = lib.mkBefore [ "networkmanager" ];
    }) config.strata.users;
  };
}
