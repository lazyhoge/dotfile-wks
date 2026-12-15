{ config, lib, ... }:
let
  cfg = config.lh.desktop.audio;
in
{
  options.lh.desktop.audio.enable = lib.mkEnableOption "PipeWire によるオーディオ";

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
