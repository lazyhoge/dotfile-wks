{
  # 全モジュールを import する。個々の有効化は lh.desktop.*.enable で制御する
  # (imports は config に依存できないため、mkIf は各モジュール側に置く)。
  imports = [
    ./audio.nix
    ./fcitx5.nix
    ./fonts.nix
    ./gnome.nix
    ./hyprland.nix
  ];

  programs.dconf.enable = true;
}
