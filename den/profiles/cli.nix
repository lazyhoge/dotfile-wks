# 組 cli (aspect strata.cli): 端末だけで使う home。今の profiles/home/cli.nix と同じ中身。GUI の依存を持たない。
{ strata, ... }:
{
  strata.cli = {
    includes = [
      strata.shell
      strata.git
      strata.ssh
      strata.devtools
    ];
    homeManager = {
      programs.home-manager.enable = true; # home-manager自身でhome-managerを有効化

      # 単独の home-manager の世代は ~/.local/state/nix/profiles に積まれる。
      # NixOS 側の nix.gc (features/nix-defaults) は /nix/var/nix/profiles しか刈らないので、こちらはユーザの systemd timer で別途刈る。
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
    };
  };
}
