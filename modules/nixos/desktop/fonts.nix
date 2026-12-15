{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lh.desktop.fonts;
  shared = import ../../shared/fonts.nix pkgs;
in
{
  options.lh.desktop.fonts.enable = lib.mkEnableOption "フォント (Noto CJK + UDEV Gothic)";

  # GDM など、ユーザの外で描くものに要る。ユーザの中は homeModules.fonts も同じ一覧を入れる。
  config = lib.mkIf cfg.enable {
    fonts = {
      inherit (shared) packages;
      fontDir.enable = true;
      fontconfig.defaultFonts = shared.defaultFonts;
    };
  };
}
