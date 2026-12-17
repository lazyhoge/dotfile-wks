# strata.users: この機械にアカウントを作る (core)。通常のユーザを作り、admin なら wheel に入れるだけ。
# シェル・グループなどの中身の都合は、中身 (den/features/network-manager.nix など) が config.strata.users を見て足す。
{ config, lib, ... }:
let
  cfg = config.strata.users;
in
{
  options.strata.users = lib.mkOption {
    default = { };
    description = ''
      この機械にアカウントを作るユーザ。名前ごとに通常のユーザを作り、admin なら wheel に入れる。
      機械の aspect の nixos に `strata.users.<名前>.admin = true;` のように書く。
    '';
    example = {
      alice.admin = true;
      bob = { };
    };
    type = lib.types.attrsOf (
      lib.types.submodule {
        options.admin = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "管理者にする (wheel グループに入れる)。";
        };
      }
    );
  };

  config = lib.mkIf (cfg != { }) {
    users.users = lib.mapAttrs (_: u: {
      isNormalUser = true;
      extraGroups = lib.optional u.admin "wheel";
    }) cfg;
  };
}
