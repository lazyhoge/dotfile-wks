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
  options.strata.users = lib.mkOption {
    default = { };
    description = ''
      この機械にアカウントを作るユーザ。名前ごとに、通常のユーザ (zsh・NetworkManager のグループ) を作る。
      lib.mkHost の `users` がここに入る。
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
    # home-manager 側の zsh の設定に要る
    programs.zsh.enable = true;

    users.users = lib.mapAttrs (_: u: {
      isNormalUser = true;
      extraGroups = [ "networkmanager" ] ++ lib.optional u.admin "wheel";
      shell = pkgs.zsh;
    }) cfg;
  };
}
