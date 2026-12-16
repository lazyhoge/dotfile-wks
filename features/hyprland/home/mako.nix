{ config, lib, ... }:
{
  config = lib.mkIf config.strata.hyprland.enable {
    # 通知デーモン。notify-send（週次レビューのタイマーなど）と udiskie の通知の送り先。
    #
    # home-manager の mako モジュールは dbus.packages に mako を入れるので、
    # org.freedesktop.Notifications 宛ての最初の通知で D-Bus が mako を起動する。
    # exec-once で常駐させる必要はない。
    # GNOME でログインしたときは gnome-shell が先にこの名前を取るので、起動されない。
    services.mako = {
      enable = true;
      settings = {
        # mako の既定は 0（消えない）。マウントの通知まで溜まるので 10 秒で消す。
        default-timeout = 10000;
        # 失敗の通知（notify-send -u critical）は、見るまで残す。
        "urgency=critical" = {
          default-timeout = 0;
        };
      };
    };
  };
}
