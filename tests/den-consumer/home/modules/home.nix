# このユーザの home: 名前・選ぶ機能・git の値。strata の例 (den/example.nix) と同じ組み合わせ。
# home は OS とは別に当てる単独の home-manager。ユーザの aspect が、home の分を選ぶ。
{
  den,
  strata,
  mine,
  inputs,
  ...
}:
let
  system = "x86_64-linux";
  username = "example-user";
in
{
  den.migrations.user-host-content.acknowledged = true;

  # 単独の home は osConfig を渡さない
  den.schema.home =
    { home, ... }:
    {
      config.pkgs = import inputs.nixpkgs {
        inherit (home) system;
        config.allowUnfree = true;
      };
      config.instantiate = inputs.home-manager.lib.homeManagerConfiguration;
    };

  den.homes.${system} = {
    # NixOS の上 (strata の機械 example-host-den に向ける) と、NixOS 以外。違いは strata.hostOs だけ
    "${username}@example-host-den" = { };
    "${username}@example-ubuntu" = { };
    # 私的な機能 (mine.greeting) を足した home
    "${username}@example-private" = { };
  };
  den.aspects."${username}@example-host-den".homeManager.strata.hostOs = "nixos";
  den.aspects."${username}@example-ubuntu".homeManager.strata.hostOs = "genericLinux";
  den.aspects."${username}@example-private" = {
    includes = [ mine.greeting ];
    homeManager.strata.hostOs = "nixos";
  };

  den.aspects.${username} = {
    includes = [
      den.batteries.define-user
      strata.core
      strata.cli
      strata.desktop-hyprland
      strata.desktop-apps
    ];
    homeManager =
      { config, ... }:
      {
        home.stateVersion = "26.05";
        strata.git.signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
        programs.git.settings.user = {
          name = "Example User";
          email = "user@example.invalid";
        };
      };
  };
}
