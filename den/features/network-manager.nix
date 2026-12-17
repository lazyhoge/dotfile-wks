# 機能 network-manager (aspect strata.network-manager): NetworkManager と、strata.users のユーザの networkmanager グループ。
# strata.users は仕組み (strata.core) が宣言する。OS の分は機械の aspect が選ぶ。
{ lib, ... }:
{
  strata.network-manager.nixos =
    { config, ... }:
    {
      networking.networkmanager.enable = lib.mkDefault true;

      users.users = lib.mapAttrs (_: _: {
        extraGroups = lib.mkBefore [ "networkmanager" ];
      }) config.strata.users;
    };
}
