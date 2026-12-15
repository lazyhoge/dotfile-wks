{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lh.desktop.fonts;
in
{
  options.lh.desktop.fonts.enable = lib.mkEnableOption "フォント (Noto CJK + UDEV Gothic)";

  config = lib.mkIf cfg.enable {
    fonts = {
      packages = with pkgs; [
        noto-fonts-color-emoji
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-cjk-serif
        # 等幅の日本語。半角:全角 = 1:2。NF 版は Nerd Font のアイコン入り。
        udev-gothic-nf
      ];
      fontDir.enable = true;
      fontconfig.defaultFonts = {
        serif = [
          "Noto Serif CJK JP"
          "Noto Color Emoji"
        ];
        sansSerif = [
          "Noto Sans CJK JP"
          "Noto Color Emoji"
        ];
        # CJK を Noto 任せにすると fontconfig が繁体字の Mono CJK TC を掴み、
        # 句読点が全角枠の中央に来るため、JP を明示する。
        monospace = [
          "UDEV Gothic NF"
          "Noto Sans Mono CJK JP"
          "Noto Color Emoji"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };
}
