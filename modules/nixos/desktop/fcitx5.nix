{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lh.desktop.fcitx5;
in
{
  options.lh.desktop.fcitx5.enable = lib.mkEnableOption "fcitx5 + mozc の日本語入力";

  config = lib.mkIf cfg.enable {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        addons = with pkgs; [
          fcitx5-mozc
          fcitx5-gtk
        ];
        waylandFrontend = true;
        # 入力方式のグループは mozc 単独にする。キーボード配列を足して入力方式が2つになると、
        # 切り替えキーが有効/無効の切り替えから入力方式の巡回に変わり、意図せず英字になることがある。
        # fcitx5 は ~/.config/fcitx5/ に同名のファイルがあるとそちらだけを読み、/etc/xdg 側とは混ぜない。
        # すでに使っている環境では、~/.config 側が優先されることに注意する。
        settings.inputMethod = {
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
      };
    };

    environment.systemPackages = [ pkgs.kdePackages.fcitx5-configtool ];
  };
}
