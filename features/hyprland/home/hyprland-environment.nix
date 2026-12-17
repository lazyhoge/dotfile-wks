{ config, lib, ... }:

{
  config = lib.mkIf config.strata.hyprland.enable {
    home = {
      sessionVariables = {
        BROWSER = config.strata.hyprland.browser;
        TERMINAL = config.strata.hyprland.terminal;

        CLUTTER_BACKEND = "wayland";
      };
    };

    # ここに XDG_CURRENT_DESKTOP / XDG_SESSION_DESKTOP / XDG_SESSION_TYPE は置かない。
    # home.sessionVariables は hm-session-vars.sh 経由で全セッションに効くため、
    # GNOME でログインしても XDG_CURRENT_DESKTOP=Hyprland になり、
    # portal の選択などが狂う。これらはセッション側 (wayland-sessions の
    # .desktop と Hyprland 自身) が設定するので、宣言する必要がない。
    #
    # WLR_* も置かない。Hyprland は 0.39 で wlroots を離れ aquamarine に
    # 移ったので、WLR_NO_HARDWARE_CURSORS などは 0.49 では読まれない。
    # __GL_VRR_ALLOWED は NVIDIA 専用なので置かない。
  };
}
