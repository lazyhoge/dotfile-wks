# この機械: 名前・hardware・ユーザ・選ぶ機能。strata の例 (den/example.nix) の example-host-den と同じ組み合わせ。
# OS の分は機械の aspect が選ぶ。機械の側のユーザは、アカウントを作るだけ (home はユーザの flake が別に当てる)。
{
  den,
  strata,
  inputs,
  ...
}:
let
  system = "x86_64-linux";
  username = "example-user";
in
{
  # ユーザの aspect の OS の分は機械へ届けない (OS の分は機械の aspect が選ぶ)
  den.migrations.user-host-content.acknowledged = true;

  den.hosts.${system}.example-host-den = {
    hostName = "example-host";
    users.${username} = { };
  };

  den.aspects.example-host-den = {
    includes = [
      den.batteries.hostname
      strata.core
      strata.desktop-gnome
      strata.hyprland
      strata.wireshark
      strata.secure-boot-shim
    ];
    nixos =
      { pkgs, ... }:
      {
        # 自分の機械の hardware-configuration.nix に替える (これは strata の試験用の仮の値)
        imports = [ (inputs.strata + "/tests/fixtures/hardware-configuration.nix") ];
        system.stateVersion = "26.05";
        strata.users.${username}.admin = true;
        programs.zsh.enable = true;
        users.users.${username}.shell = pkgs.zsh;
        strata.secureBootShim.loaderDirs = [
          "nixos-shim"
          "ubuntu"
        ];
        boot.loader.efi.efiSysMountPoint = "/boot/efi";
      };
  };
}
