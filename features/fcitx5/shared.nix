# fcitx5 の宣言の正本 (NixOS の lh.desktop.fcitx5 と home-manager の homeModules.fcitx5 が読む)。
# pkgs を受け取り、{ addons; inputMethod; } を返す。inputMethod は profile の中身。
pkgs: {
  addons = with pkgs; [
    fcitx5-mozc
    fcitx5-gtk
  ];

  # 入力方式のグループは mozc 単独にする。キーボード配列を足して入力方式が2つになると、
  # 切り替えキーが有効/無効の切り替えから入力方式の巡回に変わり、意図せず英字になることがある。
  # fcitx5 は ~/.config/fcitx5/ に同名のファイルがあるとそちらだけを読み、システム側 (XDG_CONFIG_DIRS) とは混ぜない。
  # すでに使っている環境では、~/.config 側が優先されることに注意する。
  inputMethod = {
    "Groups/0" = {
      Name = "デフォルト";
      "Default Layout" = "us";
      DefaultIM = "mozc";
    };
    "Groups/0/Items/0" = {
      Name = "mozc";
      Layout = "";
    };
    GroupOrder."0" = "デフォルト";
  };
}
