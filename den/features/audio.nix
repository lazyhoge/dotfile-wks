# 機能 audio (aspect strata.audio): PipeWire によるオーディオ。OS の分は機械の aspect が選ぶ。
{
  strata.audio.nixos = {
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
  };
}
