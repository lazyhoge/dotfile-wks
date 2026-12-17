# 「標準の機械」の NixOS の役割。名前・値を受け取らない素のモジュールで、flake.nix の nixosModules.profile-workstation として出る。
# 部品 (nixosModules.default) を読み、有効にする機能を並べる。
# ホスト名・stateVersion・ユーザ・hardware・Secure Boot の shim と ESP の位置は、機械の側 (lib.mkHost) が決める。
# lib.mkHost の modules に渡す (例: modules = [ strata.nixosModules.profile-workstation ])。

{ config, lib, ... }:
{
  # ------------------------------------------------------------------
  # このホストで有効にするモジュール
  # 部品は flake.nix の nixosModules (実体は features/*/nixos.nix)。core (仕組み) と base (常に効く土台) は常に有効。
  # 利用者は `strata.<名前>.enable = false` で1つだけ切れる。
  # ------------------------------------------------------------------
  strata = {
    audio.enable = lib.mkDefault true;
    # 日本語入力は、GNOME は OS の側の ibus + mozc (strata.gnome)、Hyprland は home の側の fcitx5。全セッションを fcitx5 にそろえるときは README の「全セッションを fcitx5 にそろえる」
    fcitx5.enable = lib.mkDefault false;
    fonts.enable = lib.mkDefault true;
    gnome.enable = lib.mkDefault true;
    hyprland.enable = lib.mkDefault true;
    wireshark.enable = lib.mkDefault true;
  };

  # ログイン画面で最初に選ばれているセッション (GDM は利用者が最後に選んだものを覚えるので、
  # 一度 GNOME を選ぶと次からは GNOME になる)。
  # Hyprland を切った機械では項目が無いので、既定の選びに任せる。
  services.displayManager.defaultSession = lib.mkIf config.strata.hyprland.enable (
    lib.mkDefault "strata-hyprland"
  );
}
