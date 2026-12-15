# 開発用ワークステーションの NixOS (Secure Boot 有効のまま動かす)。ホスト名・ユーザ名は flake.nix の先頭で決める
# この repo の作者の機械の例。部品 (flake.nix の nixosModules.default) を使っている。

{
  config,
  inputs,
  lib,
  pkgs,
  username,
  hostname,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    inputs.self.nixosModules.default
  ];

  # ------------------------------------------------------------------
  # このホストで有効にするモジュール
  # 部品は flake.nix の nixosModules (実体は modules/nixos/ 配下)。core は常に有効。
  # ------------------------------------------------------------------
  lh = {
    hardware.secureBootShim = {
      enable = true;
      loaderDirs = [
        "nixos-shim"
        "ubuntu"
      ];
    };

    desktop = {
      audio.enable = true;
      # fcitx5 は home-manager 側 (home/default.nix の lh.fcitx5) に試しに移した。戻すときは README の「fcitx5 を NixOS 側へ戻す」
      fcitx5.enable = false;
      fonts.enable = true;
      gnome.enable = true;
      hyprland.enable = true;
    };

    apps.wireshark.enable = true;
  };

  # GNOME は i18n.inputMethod を ibus で mkDefault 有効にし、GTK_IM_MODULE=ibus などを全セッションに出す。
  # NixOS 側の fcitx5 が有効なときはそれが上書きしていたが、home-manager 側へ移すと ibus が残り、
  # Hyprland の fcitx5 と食い違うので、NixOS 側の fcitx5 が無効のあいだは切る。
  i18n.inputMethod.enable = lib.mkIf (!config.lh.desktop.fcitx5.enable) false;

  # ログイン画面で最初に選ばれているセッション (GDM は利用者が最後に選んだものを覚えるので、
  # 一度 GNOME を選ぶと次からは GNOME になる)。
  services.displayManager.defaultSession = "hyprland";

  # hostname は flake.nix の specialArgs から受け取る
  networking.hostName = hostname;

  # ESP は /boot/efi に載せる (hardware-configuration.nix の fileSystems と揃える)
  boot.loader.efi.efiSysMountPoint = "/boot/efi";

  # home-manager 側の zsh の設定に要る
  programs.zsh.enable = true;

  # username は flake.nix の specialArgs から受け取る
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "wireshark" # パケットを取る権限 (lh.apps.wireshark)
    ];
    shell = pkgs.zsh;
  };

  system.stateVersion = "26.05";
}
