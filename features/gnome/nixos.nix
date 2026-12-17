{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.strata.gnome;
  # NixOS の側の fcitx5 (strata.fcitx5) が有効なときは、そちらが入力方式を決める
  useIbus = !config.strata.fcitx5.enable;
in
{
  options.strata.gnome.enable = lib.mkEnableOption "GNOME デスクトップ環境 (GDM)";

  config = lib.mkIf cfg.enable {
    # gdm / gnome は 26.05 で services.xserver の下から外れた。
    # X11 に限らない (GDM も GNOME も Wayland で動く) ため、
    # services.displayManager / services.desktopManager 直下に移っている。
    services.xserver.enable = true;
    services.displayManager.gdm.enable = true;
    services.desktopManager.gnome.enable = true;
    programs.dconf.enable = true;

    # 日本語入力: GNOME のセッションは OS の側の ibus + mozc で打てる (home-manager を持たないユーザでも、
    # ログインした直後から)。GNOME のモジュールが ibus を mkDefault で有効にするので、その既定を活かし、
    # エンジンに mozc を足す。NixOS の側の fcitx5 が有効なときは何もしない (fcitx5 が決める)。
    # ibus の環境変数 (GTK_IM_MODULE=ibus など) は全セッションに出る。Hyprland のセッションの中では、
    # home の側の入口 (features/hyprland/home/session.nix) が fcitx5 用に付け替える。
    i18n.inputMethod = lib.mkIf useIbus {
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
