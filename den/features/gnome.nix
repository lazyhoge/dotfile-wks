# 機能 gnome (aspect strata.gnome): GNOME デスクトップ環境 (GDM)。OS の分は機械の aspect が選ぶ。
{ lib, ... }:
{
  strata.gnome.nixos =
    { config, pkgs, ... }:
    let
      # NixOS の側の入力方式が ibus のときだけ、下の dconf の既定 (ibus の mozc) を置く。
      # fcitx5 (strata.fcitx5) が i18n.inputMethod.type を決めていれば、そちらが入力方式を決める。
      useIbus = config.i18n.inputMethod.type == "ibus";
    in
    {
      # gdm / gnome は 26.05 で services.xserver の下から外れた。
      # X11 に限らない (GDM も GNOME も Wayland で動く) ため、
      # services.displayManager / services.desktopManager 直下に移っている。
      services.xserver.enable = true;
      services.displayManager.gdm.enable = true;
      services.desktopManager.gnome.enable = true;
      programs.dconf.enable = true;

      # 日本語入力: GNOME のセッションは OS の側の ibus + mozc で打てる (home-manager を持たないユーザでも、
      # ログインした直後から)。GNOME のモジュールが ibus を mkDefault で有効にするので、その既定を活かし、
      # エンジンに mozc を足す。値はどれも mkDefault なので、NixOS の側の fcitx5 (strata.fcitx5) が
      # 選ばれていれば、そちらの値が勝って ibus は使われない。
      # ibus の環境変数 (GTK_IM_MODULE=ibus など) は全セッションに出る。Hyprland のセッションの中では、
      # home の側の入口 (_hyprland/home/session.nix) が fcitx5 用に付け替える。
      i18n.inputMethod = {
        enable = lib.mkDefault true;
        type = lib.mkDefault "ibus";
        ibus.engines = lib.mkDefault [ pkgs.ibus-engines.mozc ];
      };

      # 全ユーザの既定の入力ソースに mozc を入れる (システムの dconf の既定なので、ユーザ自身の設定が優先される)。
      programs.dconf.profiles.user.databases = lib.mkIf useIbus [
        {
          settings."org/gnome/desktop/input-sources".sources = [
            (lib.gvariant.mkTuple [
              "ibus"
              "mozc-jp"
            ])
          ];
        }
      ];
    };
}
