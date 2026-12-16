{ config, lib, ... }:
{
  config = lib.mkIf config.strata.hyprland.enable {
    # 履歴付きのクリップボード。wl-paste --watch がコピーのたびに cliphist へ
    # 保存し、Super+V (config.nix) で rofi から選んで貼り直す。
    services.cliphist = {
      enable = true;
      # 画像も履歴に残す (スクリーンショットの grimblast copy を含む)。
      # 画像用に cliphist-images.service がもう1本立つ。
      allowImages = true;
      # 既定の wayland.systemd.target (graphical-session.target) ではなく
      # hyprland-session.target に紐づける。理由は waybar と同じで、前者は
      # Hyprland を抜けても active のままなので、入り直したときに Wayland
      # ソケットを失った wl-paste が上がり直さない (waybar/default.nix を参照)。
      systemdTargets = [ "hyprland-session.target" ];
    };
  };
}
