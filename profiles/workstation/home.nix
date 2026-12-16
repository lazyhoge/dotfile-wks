# 「標準の機械」の home-manager (部品 homeModules.default を読み、有効にする機能を並べる)。lib.mkMachine (lib/default.nix) が組む

{
  config,
  inputs,
  lib,
  username,
  git,
  ...
}:
{
  imports = [ inputs.self.homeModules.default ];

  # username は mkMachine の extraSpecialArgs から受け取る
  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05";
  };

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
    # fcitx5 は home-manager 側に置く (試し)。NixOS 側 strata.fcitx5 とはどちらか一方だけ有効にする。
    fcitx5.enable = lib.mkDefault true;
  };

  # git の名前とメールは mkMachine の引数 git から受ける (部品の git.nix には入れない)
  programs.git.settings.user = {
    inherit (git) name email;
  };

  # git の署名鍵 (この機械で `ssh-keygen -t ed25519` して作る。README の「ssh と git の署名」)。
  # 鍵が無い間はコミットが署名で落ちる。
  strata.git.signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";

  # home-managerで管理する設定
  programs.home-manager.enable = true; # home-manager自身でhome-managerを有効化

  # 単独の home-manager の世代は ~/.local/state/nix/profiles に積まれる。
  # NixOS 側の nix.gc (features/core/nixos/nix.nix) は root として走り
  # /nix/var/nix/profiles しか刈らないため、こちらはユーザの systemd timer で別途刈る。
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
}
