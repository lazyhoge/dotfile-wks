# 「標準の機械」の NixOS (Secure Boot 有効のまま動かす)。lib.mkMachine (lib/default.nix) が組む。
# ホスト名・ユーザ名・hardware は mkMachine の引数で受ける (hardware は mkMachine が modules の先頭に足す)。
# 部品 (flake.nix の nixosModules.default) を使っている。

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
    inputs.self.nixosModules.default
  ];

  # ------------------------------------------------------------------
  # このホストで有効にするモジュール
  # 部品は flake.nix の nixosModules (実体は features/*/nixos.nix)。core は常に有効。
  # ------------------------------------------------------------------
  strata = {
    secureBootShim = {
      enable = lib.mkDefault true;
      loaderDirs = [
        "nixos-shim"
        "ubuntu"
      ];
    };

    audio.enable = lib.mkDefault true;
    # fcitx5 は home-manager 側 (profiles/workstation/home.nix の strata.fcitx5) に試しに移した。戻すときは README の「fcitx5 を NixOS 側へ戻す」
    fcitx5.enable = lib.mkDefault false;
    fonts.enable = lib.mkDefault true;
    gnome.enable = lib.mkDefault true;
    hyprland.enable = lib.mkDefault true;
    wireshark.enable = lib.mkDefault true;
  };

  # GNOME は i18n.inputMethod を ibus で mkDefault 有効にし、GTK_IM_MODULE=ibus などを全セッションに出す。
  # NixOS 側の fcitx5 が有効なときはそれが上書きしていたが、home-manager 側へ移すと ibus が残り、
  # Hyprland の fcitx5 と食い違うので、NixOS 側の fcitx5 が無効のあいだは切る。
  i18n.inputMethod.enable = lib.mkIf (!config.strata.fcitx5.enable) false;

  # ログイン画面で最初に選ばれているセッション (GDM は利用者が最後に選んだものを覚えるので、
  # 一度 GNOME を選ぶと次からは GNOME になる)。
  services.displayManager.defaultSession = "hyprland";

  # hostname は mkMachine の specialArgs から受け取る
  networking.hostName = hostname;

  # ESP は /boot/efi に載せる (hardware-configuration.nix の fileSystems と揃える)
  boot.loader.efi.efiSysMountPoint = "/boot/efi";

  # home-manager 側の zsh の設定に要る
  programs.zsh.enable = true;

  # username は mkMachine の specialArgs から受け取る
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "wireshark" # パケットを取る権限 (strata.wireshark)
    ];
    shell = pkgs.zsh;
  };

  system.stateVersion = "26.05";
}
