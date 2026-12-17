# 組 cli (aspect strata.cli): 端末だけで使う home。仕組みと端末の機能を並べる。GUI の依存を持たない。
{ strata, ... }:
{
  strata.cli = {
    includes = [
      strata.core
      strata.shell
      strata.git
      strata.ssh
      strata.devtools
    ];
    homeManager = {
      programs.home-manager.enable = true; # home-manager自身でhome-managerを有効化

      # 単独の home-manager の世代は ~/.local/state/nix/profiles に積まれる。
      # NixOS 側の nix.gc (den/features/nix-defaults.nix) は /nix/var/nix/profiles しか刈らないので、こちらはユーザの systemd timer で別途刈る。
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
    };
  };
}
