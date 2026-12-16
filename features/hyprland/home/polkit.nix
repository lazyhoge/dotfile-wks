{ config, lib, ... }:
{
  config = lib.mkIf config.strata.hyprland.enable {
    # 権限の確認ダイアログ (udiskie・NetworkManager など) を出す常駐 (polkit の agent)。
    # GNOME のセッションは自分の agent を持つので、hyprland-session.target (Hyprland が起こす) にだけ結ぶ。
    # 既定の graphical-session.target のままだと、GNOME でも起動して agent が二重になる。
    services.hyprpolkitagent.enable = true;
    systemd.user.services.hyprpolkitagent = {
      Unit = {
        PartOf = lib.mkForce [ "hyprland-session.target" ];
        After = lib.mkForce [ "hyprland-session.target" ];
      };
      Install.WantedBy = lib.mkForce [ "hyprland-session.target" ];
    };
  };
}
