# ログイン画面 (GDM など) の項目。中身が `strata.sessionEntries.<名前> = { displayName; desktopNames; }` と宣言すると、
# den/_core/session-entry.nix が項目 (<名前>.desktop と起動役) を作り、services.displayManager.sessionPackages に入れる。
# 仕組みは項目の名前を知らない。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  mkSessionEntry = import ../session-entry.nix;
in
{
  options.strata.sessionEntries = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          displayName = lib.mkOption {
            type = lib.types.str;
            description = "ログイン画面に出る名前 (Name=)。";
          };
          desktopNames = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            description = "XDG_CURRENT_DESKTOP に入る名前 (DesktopNames=。複数なら ; でつなぐ)。";
          };
        };
      }
    );
    default = { };
    example = {
      my-desktop = {
        displayName = "My Desktop (strata)";
        desktopNames = [ "MyDesktop" ];
      };
    };
    description = ''
      ログイン画面の項目。名前ごとに、項目 (strata-<名前>.desktop) とその起動役 (strata-<名前>-launch) を作る。
      起動役は、ユーザの home-manager の現在の世代の入口 (strata-<名前>-session) を起動するだけ (版を持たない)。
    '';
  };

  config.services.displayManager.sessionPackages = lib.mapAttrsToList (
    name: e:
    (mkSessionEntry pkgs {
      inherit name;
      inherit (e) displayName desktopNames;
    }).package
  ) config.strata.sessionEntries;
}
