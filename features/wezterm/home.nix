{ config, lib, ... }:
{
  options.strata.wezterm.enable = lib.mkEnableOption "端末 wezterm";

  config = lib.mkIf config.strata.wezterm.enable {
    programs.wezterm = {
      enable = true;
      # settings に書く (home-manager が `local config = wezterm.config_builder()` を用意し、最後に return する)。
      # extraConfig だけだと config が定義されず、`config.font = …` が nil の index で落ちる。
      # font を省略すると CJK が fontconfig のフォールバックに落ち、繁体字のフェイスを掴むことがある。
      # 句読点が全角枠の中央に来るのを避けるため、日本語の字形を持つフォントを明示する。
      settings.font = lib.generators.mkLuaInline ''
        wezterm.font_with_fallback {
          'UDEV Gothic NF',
          'Noto Sans Mono CJK JP',
          'Noto Color Emoji',
        }
      '';
    };
  };
}
