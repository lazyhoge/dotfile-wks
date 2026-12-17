# Hyprland のログイン画面の項目の宣言の正本 (NixOS の strata.sessionEntries.hyprland と、
# NixOS 以外の strata-setup-host の手順 (home 側) が読む)。項目を作る関数は core/session-entry.nix。
{
  name = "hyprland";
  displayName = "Hyprland (strata)";
  desktopNames = [ "Hyprland" ];
}
