# ログイン画面 (GDM など) の項目と、その起動役を作る関数。NixOS (den/_core/nixos/session-entries.nix) と、NixOS 以外の
# strata-setup-host (中身が持つ provisioners。例: Hyprland の den/features/_hyprland/home) が同じものを使う。
# flake の `lib.mkSessionEntry` としても出る (外の中身が自分の項目を作れる)。
#
#   mkSessionEntry pkgs { name = "my-desktop"; displayName = "My Desktop (strata)"; desktopNames = [ "MyDesktop" ]; }
#
# 項目は版を持たない。項目の Exec は起動役 (strata-<名前>-launch) の絶対パス1つだけで、起動役は
# ユーザの home-manager の現在の世代の入口 (strata-<名前>-session) を exec するだけ。
# デスクトップの版・portal・環境は home の世代が決めるので、OS の側は home の更新に追従しなくてよい。
#
# Exec に sh -c '…' を直接書かない理由: GDM は Exec の値を二重引用符で包んで自分の起動役に渡すので、
# 値の中に引用符があると壊れ、黙って既定のセッション (GNOME) に落ちる (Ubuntu 24.04 の VM で確かめた)。
# 引用符も空白も無い絶対パスなら、どのログイン画面でも同じに読める。
pkgs:
{
  # 短い名前 (例: my-desktop)。項目は strata-<name>.desktop、起動役は strata-<name>-launch になる
  name,
  displayName,
  desktopNames,
}:
rec {
  sessionName = "strata-${name}";
  launcherName = "strata-${name}-launch";

  # 起動役の中身。固定の文で、store のパスを含まない (NixOS 以外では /usr/local/libexec に写す)
  # home に入口が無いとき (ログイン画面で項目を選んだが、そのユーザの home に対応する中身が無い) は、黙って
  # ログイン画面に戻さず、理由と直し方を標準エラー (ログイン画面から起動されるとユーザの journal に入る) に出して 1 で終わる。
  launcherText = ''
    #!/bin/sh
    # strata: ユーザの home-manager の現在の世代の ${builtins.head desktopNames} を起動する (版は home の世代が決める)
    entry="$HOME/.local/state/home-manager/gcroots/current-home/home-path/bin/strata-${name}-session"
    if [ ! -f "$entry" ] || [ ! -x "$entry" ]; then
      printf 'strata: このユーザの home に %s の入口が無い (%s)。ユーザの flake に、この項目に対応する中身を足して nix run .#switch を打つ。それまでは、ログイン画面で別のセッションを選ぶ\n' ${pkgs.lib.escapeShellArg displayName} "$entry" >&2
      exit 1
    fi
    exec "$entry"
  '';

  # 項目の中身。launcherPath は起動役の絶対パス
  desktopText = launcherPath: ''
    [Desktop Entry]
    Name=${displayName}
    Exec=${launcherPath}
    Type=Application
    DesktopNames=${builtins.concatStringsSep ";" desktopNames}
  '';

  launcher = pkgs.writeTextFile {
    name = launcherName;
    executable = true;
    destination = "/libexec/${launcherName}";
    text = launcherText;
  };

  # NixOS の services.displayManager.sessionPackages に入れるもの
  package = pkgs.writeTextFile {
    name = "${sessionName}-session-entry";
    destination = "/share/wayland-sessions/${sessionName}.desktop";
    text = desktopText "${launcher}/libexec/${launcherName}";
    passthru = {
      providedSessions = [ sessionName ];
      inherit launcher;
    };
  };

  # NixOS 以外の strata-setup-host が、置き先に合わせて @launcher@ を書き換えて置くもの
  desktopTemplate = pkgs.writeText "${sessionName}.desktop.in" (desktopText "@launcher@");
}
