# 「標準の機械」の NixOS (Secure Boot 有効のまま動かす)。lib.mkMachine (lib/default.nix) が組む。
# ホスト名・ユーザ名・hardware は mkMachine の引数で受ける (hardware は mkMachine が modules の先頭に足す)。
# 部品 (flake.nix の nixosModules.default) を使っている。

{
  inputs,
  lib,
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
    audio.enable = lib.mkDefault true;
    # fcitx5 は home-manager 側 (profiles/workstation/home.nix の strata.fcitx5) に試しに移した。戻すときは README の「fcitx5 を NixOS 側へ戻す」
    fcitx5.enable = lib.mkDefault false;
    fonts.enable = lib.mkDefault true;
    gnome.enable = lib.mkDefault true;
    hyprland.enable = lib.mkDefault true;
    wireshark.enable = lib.mkDefault true;
  };

  # ログイン画面で最初に選ばれているセッション (GDM は利用者が最後に選んだものを覚えるので、
  # 一度 GNOME を選ぶと次からは GNOME になる)。
  services.displayManager.defaultSession = lib.mkDefault "hyprland";

  # hostname は mkMachine の specialArgs から受け取る
  networking.hostName = hostname;

  # アカウントは strata.users (features/core/nixos/users.nix) が作る。username は mkMachine の specialArgs から受け取る
  strata.users.${username}.admin = true;

  system.stateVersion = "26.05";
}
