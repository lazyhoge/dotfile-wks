# 組 cli (home-manager): 端末だけで使う home。homeModules.cli として出る。GUI の依存を持たない。
# 部品 (homeModules.default) を読み、有効にする部品を並べるだけ。
# ユーザ名・ホームディレクトリ・stateVersion はユーザの側 (lib.mkHome) が決める。git の名前とメールは利用者が modules に書く
# (features/git/home.nix が CHANGE-ME を検査する)。署名鍵 (strata.git.signingKey) は組が決めない。
{ lib, ... }:
{
  strata = {
    shell.enable = lib.mkDefault true;
    git.enable = lib.mkDefault true;
    ssh.enable = lib.mkDefault true;
    devtools.enable = lib.mkDefault true;
  };

  programs.home-manager.enable = true; # home-manager自身でhome-managerを有効化

  # 単独の home-manager の世代は ~/.local/state/nix/profiles に積まれる。
  # NixOS 側の nix.gc (features/nix-defaults) は root として走り
  # /nix/var/nix/profiles しか刈らないため、こちらはユーザの systemd timer で別途刈る。
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
}
