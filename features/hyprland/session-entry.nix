# ログイン画面 (GDM など) の項目と、その起動役。NixOS (features/hyprland/nixos.nix) と、NixOS 以外の
# strata-setup-host (features/host-os/setup-host.nix) が同じものを使う。
#
# 項目は版を持たない。項目の Exec は起動役 (strata-hyprland-launch) の絶対パス1つだけで、起動役は
# ユーザの home-manager の現在の世代の入口 (strata-hyprland-session) を exec するだけ。
# Hyprland の版・portal・環境は home の世代が決めるので、OS の側は home の更新に追従しなくてよい。
#
# Exec に sh -c '…' を直接書かない理由: GDM は Exec の値を二重引用符で包んで自分の起動役に渡すので、
# 値の中に引用符があると壊れ、黙って既定のセッション (GNOME) に落ちる (Ubuntu 24.04 の VM で確かめた)。
# 引用符も空白も無い絶対パスなら、どのログイン画面でも同じに読める。
pkgs: rec {
  name = "strata-hyprland";
  launcherName = "strata-hyprland-launch";

  # 起動役の中身。固定の文で、store のパスを含まない (NixOS 以外では /usr/local/libexec に写す)
  launcherText = ''
    #!/bin/sh
    # strata: ユーザの home-manager の現在の世代の Hyprland を起動する (版は home の世代が決める)
    exec "$HOME/.local/state/home-manager/gcroots/current-home/home-path/bin/strata-hyprland-session"
  '';

  # 項目の中身。launcherPath は起動役の絶対パス
  desktopText = launcherPath: ''
    [Desktop Entry]
    Name=Hyprland (strata)
    Exec=${launcherPath}
    Type=Application
    DesktopNames=Hyprland
  '';

  launcher = pkgs.writeTextFile {
    name = launcherName;
    executable = true;
    destination = "/libexec/${launcherName}";
    text = launcherText;
  };

  # NixOS の services.displayManager.sessionPackages に入れるもの
  package = pkgs.writeTextFile {
    name = "strata-hyprland-session-entry";
    destination = "/share/wayland-sessions/${name}.desktop";
    text = desktopText "${launcher}/libexec/${launcherName}";
    passthru = {
      providedSessions = [ name ];
      inherit launcher;
    };
  };

  # NixOS 以外の strata-setup-host が、置き先に合わせて @launcher@ を書き換えて置くもの
  desktopTemplate = pkgs.writeText "${name}.desktop.in" (desktopText "@launcher@");
}
