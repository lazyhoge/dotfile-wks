{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.strata.fcitx5;
  shared = import ./shared.nix pkgs;
in
{
  options.strata.fcitx5.enable = lib.mkEnableOption "fcitx5 + mozc の日本語入力";

  # NixOS 側の fcitx5。有効にすると GNOME の ibus (features/gnome) は使われず、全セッションで fcitx5 になる。
  # home-manager 側 (homeModules.fcitx5) は Hyprland のセッション用で、GNOME は OS 側の ibus + mozc を使う。
  config = lib.mkIf cfg.enable {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        inherit (shared) addons;
        waylandFrontend = true;
        settings.inputMethod = shared.inputMethod;
      };
    };

    environment.systemPackages = [ pkgs.kdePackages.fcitx5-configtool ];
  };
}
