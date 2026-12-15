{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lh.desktop.hyprland;
in
{
  options.lh.desktop.hyprland.enable =
    lib.mkEnableOption "Hyprland をログイン画面のセッション一覧に載せる (中身は home-manager の homeModules.hyprland)";

  config = lib.mkIf cfg.enable {
    # 役割分担:
    #   NixOS (ここ)        : 「この機械で Hyprland にログインできる」ことだけ。
    #                         ログイン画面 (GDM など) のセッション一覧に載せる。
    #   home-manager        : Hyprland 本体の起動する設定・portal・環境変数など「デスクトップの中身」
    #                         (users/lazyhoge/desktop/hyprland、homeModules.hyprland)。
    #
    # programs.hyprland.enable は使わない。それは hyprland 本体のほか portal
    # (xdg-desktop-portal-hyprland / -gtk) までシステム側に入れ、home-manager の portal と
    # 二重になるため。
    #
    # package は指定せず nixpkgs の既定に従う。home-manager 側も同じ nixpkgs を見るため、
    # システム (ログイン画面から起動される実体) とユーザ (設定・portal) で版が食い違わない。
    # 食い違っていないことは flake の checks (hyprland-same-package) で確かめる。
    services.displayManager.sessionPackages = [ pkgs.hyprland ];

    # programs.hyprland (nixos/modules/programs/wayland/{hyprland,wayland-session}.nix) が
    # 暗黙に入れていた前提のうち、GNOME が無い利用者でも要るもの。
    # GNOME 側が同じ値を立てていても衝突しないよう mkDefault で置く。
    hardware.graphics.enable = lib.mkDefault true;
    security.polkit.enable = lib.mkDefault true; # 権限の確認ダイアログ (udiskie・NetworkManager など)
    programs.xwayland.enable = lib.mkDefault true; # X11 のアプリ (Hyprland 本体の enableXWayland の既定と合わせる)
    programs.dconf.enable = lib.mkDefault true; # GTK アプリの設定の保存先 (home-manager の dconf も要る)

    # portal (xdg-desktop-portal-hyprland / -gtk) もここでは置かない。home-manager の
    # xdg.portal が ~/.nix-profile に置き、NIX_XDG_DESKTOP_PORTAL_DIR で指す。
  };
}
