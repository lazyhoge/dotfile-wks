{ lib, ... }:
{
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
}
