# タイムゾーン Asia/Tokyo と ja_JP のロケール。日本語の入力は GNOME (strata.gnome) か fcitx5 (strata.fcitx5) が持つ。
{ config, lib, ... }:
{
  options.strata.localeJa.enable = lib.mkEnableOption "タイムゾーン (Asia/Tokyo) と日本語のロケール (ja_JP.UTF-8)";

  config = lib.mkIf config.strata.localeJa.enable {
    time.timeZone = lib.mkDefault "Asia/Tokyo";
    i18n = {
      defaultLocale = lib.mkDefault "ja_JP.UTF-8";
      extraLocaleSettings = lib.genAttrs [
        "LC_ADDRESS"
        "LC_IDENTIFICATION"
        "LC_MEASUREMENT"
        "LC_MONETARY"
        "LC_NAME"
        "LC_NUMERIC"
        "LC_PAPER"
        "LC_TELEPHONE"
        "LC_TIME"
      ] (_: lib.mkDefault "ja_JP.UTF-8");
    };
  };
}
