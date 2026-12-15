{ config, lib, ... }:
let
  cfg = config.lh.desktop.hyprland;
in
{
  options.lh.desktop.hyprland.enable = lib.mkEnableOption "Hyprland (nixpkgs 版)";

  config = lib.mkIf cfg.enable {
    # package は指定せず nixpkgs の既定に従う。
    # home-manager 側 (users/lazyhoge/desktop/hyprland) も同じ nixpkgs を見るため、
    # システムとユーザで版が食い違わない。upstream flake を入力に持つと
    # flake.lock の pin と nixpkgs の版がずれ、Hyprland のバイナリが 2 つ並ぶ。
    programs.hyprland.enable = true;

    # Electron / Chromium 系を Wayland ネイティブで起動させる。
    # nixpkgs のラッパはこの変数を見て
    # --ozone-platform=wayland --enable-wayland-ime=true を付ける。
    # 既定のまま XWayland に落ちると、fcitx5 への入力経路が
    # GTK_IM_MODULE 頼みになる。一方 fcitx5.nix の waylandFrontend = true は
    # GTK_IM_MODULE / QT_IM_MODULE を意図的に設定しない (Wayland ネイティブの
    # アプリに text-input プロトコルを使わせるため) ので、
    # discord や slack で IME に切り替えられなくなる。
    environment.sessionVariables.NIXOS_OZONE_WL = "1";
  };
}
