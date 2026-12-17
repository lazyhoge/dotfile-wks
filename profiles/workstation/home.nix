# 「標準の機械」の home-manager の役割。名前・値を受け取らない素のモジュールで、flake.nix の homeModules.profile-workstation として出る。
# 部品 (homeModules.default) を読み、有効にする機能を並べる。
# lib.mkHome の modules に渡す (例: modules = [ strata.homeModules.profile-workstation ])。
# ユーザ名・ホームディレクトリ・stateVersion は、ユーザの側 (lib.mkHome) が決める。git の名前とメールは、利用者が modules に書く (features/git/home.nix が CHANGE-ME を検査する)。

{ config, lib, ... }:
{
  # 有効にする機能。利用者は `strata.<機能>.enable = false` で1つだけ切れる。
  strata = {
    shell.enable = lib.mkDefault true;
    git.enable = lib.mkDefault true;
    ssh.enable = lib.mkDefault true;
    devtools.enable = lib.mkDefault true;
    desktopApps.enable = lib.mkDefault true;
    wezterm.enable = lib.mkDefault true;
    browser.enable = lib.mkDefault true;
    fonts.enable = lib.mkDefault true;
    hyprland.enable = lib.mkDefault true;
    # fcitx5 は Hyprland のセッション用 (GNOME のセッションは OS の側の ibus + mozc を使う)。
    fcitx5.enable = lib.mkDefault true;
  };

  # git の署名鍵 (この機械で `ssh-keygen -t ed25519` して作る。README の「ssh と git の署名」)。
  # 鍵が無い間はコミットが署名で落ちる。
  strata.git.signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";

  # home-managerで管理する設定
  programs.home-manager.enable = true; # home-manager自身でhome-managerを有効化

  # 単独の home-manager の世代は ~/.local/state/nix/profiles に積まれる。
  # NixOS 側の nix.gc (features/base/nixos/nix.nix) は root として走り
  # /nix/var/nix/profiles しか刈らないため、こちらはユーザの systemd timer で別途刈る。
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
}
