# 機能 locale-ja (aspect strata.locale-ja): タイムゾーン Asia/Tokyo と ja_JP のロケール。
# 日本語の入力は GNOME (strata.gnome) か fcitx5 (strata.fcitx5) が持つ。OS の分は機械の aspect が選ぶ。
{ lib, ... }:
{
  strata.locale-ja.nixos = {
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
