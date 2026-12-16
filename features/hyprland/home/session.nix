{
  config,
  lib,
  pkgs,
  ...
}:
let
  # ログイン画面の項目 (OS の側が置く。版を持たない) が起動する入口。
  # 項目は home-manager の現在の世代 (~/.local/state/home-manager/gcroots/current-home) の
  # home-path/bin/strata-hyprland-session を指すだけで、Hyprland の版は home の世代が決める。
  # このスクリプトが起動する start-hyprland は store の絶対パスでよい (home の世代の中にあり、世代と一緒に替わる)。
  session = pkgs.writeShellApplication {
    name = "strata-hyprland-session";
    text = ''
      # ログイン画面 (GDM など) から起動されたシェルは、ログインシェルの環境 (Nix の PATH・home-manager の
      # 環境変数) を持たない。在れば読む。読む側が未設定の変数に触れても止まらないよう、-u は一時的に外す。
      set +u
      for f in \
        /etc/profile.d/nix.sh \
        "$HOME/.local/state/home-manager/gcroots/current-home/home-path/etc/profile.d/hm-session-vars.sh"; do
        # shellcheck disable=SC1090
        [ -r "$f" ] && . "$f"
      done
      set -u

      # SSH_AUTH_SOCK が空、または配布元 (Ubuntu) が入れる gpg-agent の受付なら、gcr の受付に付け替える。
      # (ssh の機能 (features/ssh) のシェルの付け替えも同じ規則)
      runtime="''${XDG_RUNTIME_DIR:-}"
      if [ -n "$runtime" ] && [ -S "$runtime/gcr/ssh" ]; then
        if [ -z "''${SSH_AUTH_SOCK:-}" ] || [ "$SSH_AUTH_SOCK" = "$runtime/gnupg/S.gpg-agent.ssh" ]; then
          export SSH_AUTH_SOCK="$runtime/gcr/ssh"
        fi
      fi

      exec ${config.wayland.windowManager.hyprland.finalPackage}/bin/start-hyprland "$@"
    '';
  };
in
{
  config = lib.mkIf config.strata.hyprland.enable {
    home.packages = [ session ];
  };
}
