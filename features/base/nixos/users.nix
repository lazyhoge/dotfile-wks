# strata.users (core/nixos/users.nix) のユーザに、中身の都合を足す: シェルは zsh、NetworkManager のグループ。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.strata.users;
in
{
  imports = [ ../../../core/nixos/users.nix ];

  config = lib.mkIf (cfg != { }) {
    # home-manager 側の zsh の設定に要る
    programs.zsh.enable = true;

    users.users = lib.mapAttrs (_: _: {
      extraGroups = lib.mkBefore [ "networkmanager" ];
      shell = pkgs.zsh;
    }) cfg;
  };
}
