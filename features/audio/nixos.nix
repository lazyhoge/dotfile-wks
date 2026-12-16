{ config, lib, ... }:
let
  cfg = config.strata.audio;
in
{
  options.strata.audio.enable = lib.mkEnableOption "PipeWire によるオーディオ";

  config = lib.mkIf cfg.enable {
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
  };
}
