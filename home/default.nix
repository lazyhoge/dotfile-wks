# lazyhoge's home configuration (部品 homeModules.dev を使う例)

{
  config,
  inputs,
  username,
  ...
}:
{
  imports = [
    inputs.self.homeModules.dev
    inputs.self.homeModules.hyprland
    inputs.self.homeModules.browser
  ];

  # username は flake.nix の extraSpecialArgs から受け取る
  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05";
  };

  # git の名前とメールはここで決める (部品の git.nix には入れない)。メールは仮の値。本人が決めたら直す。
  programs.git.settings.user = {
    name = "lazyhoge";
    email = "lazyhoge@users.noreply.github.com";
  };

  # git の署名鍵 (この機械で `ssh-keygen -t ed25519` して作る。README の「ssh と git の署名」)。
  # 鍵が無い間はコミットが署名で落ちる。
  lh.git.signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";

  # home-managerで管理する設定
  programs.home-manager.enable = true; # home-manager自身でhome-managerを有効化

  # 単独の home-manager の世代は ~/.local/state/nix/profiles に積まれる。
  # NixOS 側の nix.gc (modules/nixos/core/nix.nix) は root として走り
  # /nix/var/nix/profiles しか刈らないため、こちらはユーザの systemd timer で別途刈る。
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
}
