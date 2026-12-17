# フォントの一覧と既定のフォントの正本 (NixOS の strata.fonts と home-manager の homeModules.fonts が読む)。
# フォントの一覧と既定のフォントの正本 (機能 fonts の OS の分と home の分が読む)。
pkgs: {
  packages = with pkgs; [
    noto-fonts-color-emoji
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    # 等幅の日本語。半角:全角 = 1:2。NF 版は Nerd Font のアイコン入り。
    udev-gothic-nf
  ];

  defaultFonts = {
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
}
