# ログイン画面 (GDM など) の項目。NixOS (features/hyprland/nixos.nix) と、NixOS 以外の strata-setup-host
# (features/host-os/setup-host.nix) が同じものを使う。
#
# 項目は版を持たない。Exec は、ユーザの home-manager の現在の世代の入口 (strata-hyprland-session) を
# 起動するだけで、Hyprland の版・portal・環境は home の世代が決める。store のパスを含まないので、
# OS の側は home の更新に追従しなくてよい。
#
# Exec の書式 (Desktop Entry Specification): sh -c の引数は二重引用符で囲み、中の " と $ を \ で逃がす。
# さらに、.desktop の値の文字列では \ 自身を \\ と書く。解釈の結果は
#   sh -c 'exec "$HOME/.local/state/home-manager/gcroots/current-home/home-path/bin/strata-hyprland-session"'
# になる ($HOME は sh が展開する)。
pkgs:
let
  name = "strata-hyprland";
  entry = "$HOME/.local/state/home-manager/gcroots/current-home/home-path/bin/strata-hyprland-session";
  exec = ''sh -c "exec \\"\\${entry}\\""'';
in
pkgs.writeTextFile {
  name = "strata-hyprland-session-entry";
  destination = "/share/wayland-sessions/${name}.desktop";
  text = ''
    [Desktop Entry]
    Name=Hyprland (strata)
    Exec=${exec}
    Type=Application
    DesktopNames=Hyprland
  '';
  passthru.providedSessions = [ name ];
}
