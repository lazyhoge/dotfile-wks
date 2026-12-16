{ config, lib, ... }:
{
  config = lib.mkIf config.strata.hyprland.enable {
    # USB メモリなどを挿したら自動でマウントする常駐エージェント。
    # 実際のマウントは udisks2 が行い、udiskie はその引き金を引くだけなので、
    # 有効な udisks2 サービスが要る (GNOME を有効にしていれば入る)。
    #
    # GNOME セッションでは gnome-shell が同じ役割を持つ。udiskie.service は
    # graphical-session.target に紐づくので GNOME でログインしても起動するが、
    # マウントの実体は同じ udisks2 なので二重にはならない。
    services.udiskie = {
      enable = true;
      automount = true;

      # waybar の tray モジュールがアイコンを表示する。
      # 取り外し (アンマウント) はこのアイコンから行う。
      tray = "auto";

      # 通知の送り先は mako（mako.nix）。
      notify = true;
    };

    # tray = "auto" にすると udiskie.service に Requires=tray.target が付く。
    # tray.target は home-manager の Hyprland モジュールが定義済みで
    # (modules/services/window-managers/hyprland.nix)、WantedBy は持たないが
    # Requires= が引き金になって起動するため、ここで用意する必要はない。
    # アイコンを実際に描くのは waybar の tray モジュール。
  };
}
