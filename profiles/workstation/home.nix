# 「標準の機械」の home-manager (部品 homeModules.* を1つずつ読む)。lib.mkMachine (lib/default.nix) が組む

{
  config,
  inputs,
  username,
  git,
  ...
}:
{
  imports = [
    inputs.self.homeModules.shell
    inputs.self.homeModules.git
    inputs.self.homeModules.ssh
    # desktop-apps を devtools より先に書く (包みを通した部品は読む順の逆に並び、home.packages の並びが変わらない)
    inputs.self.homeModules.desktop-apps
    inputs.self.homeModules.devtools
    inputs.self.homeModules.wezterm
    inputs.self.homeModules.hyprland
    inputs.self.homeModules.host-os
    inputs.self.homeModules.browser
    inputs.self.homeModules.fonts
    inputs.self.homeModules.fcitx5
  ];

  # username は mkMachine の extraSpecialArgs から受け取る
  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05";
  };

  # fcitx5 は home-manager 側に置く (試し)。NixOS 側 strata.fcitx5 とはどちらか一方だけ有効にする。
  strata.fcitx5.enable = true;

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
