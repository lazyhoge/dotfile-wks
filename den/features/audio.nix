# 機能 audio (aspect strata.audio)。今の module (features/audio/) を包むだけ。aspect を includes に並べると有効になる (strata.audio.enable = true)。
# OS の分 (nixos) は機械の aspect が、home の分 (homeManager) はユーザの aspect が並べて選ぶ。
{
  strata.audio = {
    nixos = {
      imports = [ ../../features/audio/nixos.nix ];
      strata.audio.enable = true;
    };
  };
}
