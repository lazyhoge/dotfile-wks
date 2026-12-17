# Firefox。home-manager を持たない人も、ログインした直後にウェブを見られる。
{ config, lib, ... }:
{
  options.strata.firefox.enable = lib.mkEnableOption "Firefox";

  config = lib.mkIf config.strata.firefox.enable {
    programs.firefox.enable = true;
  };
}
