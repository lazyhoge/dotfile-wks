{
  config,
  lib,
  pkgs,
  ...
}:

# fcitx5 の設定の正本は features/fcitx5/shared.nix で、宣言は NixOS 側
# (strata.fcitx5。/etc/xdg/fcitx5/) か home-manager 側 (strata.fcitx5。プロファイルの
# etc/xdg/fcitx5/ を XDG_CONFIG_DIRS で渡す) に書き出される。どちらかは strata.fcitx5.declaredDir が示す。
# ただし fcitx5 は ~/.config/fcitx5/ に同名の
# ファイルがあるとそちらだけを読み、profile は毎回そこへ書き戻す。
# なので switch のたびに両者の中身を照合し、ずれていたら差分を出して知らせる。
# ずれるのは、GUI (fcitx5-configtool) や DBus で設定を変えたとき。
# そのときは NixOS 側の宣言を直すか、~/.config 側のファイルを消して宣言に戻す。
#
# 比べるのは中身だけ。fcitx5 は項目ごとの説明をコメントで書き、値に空白が
# あれば引用符で囲み、項目を独自の順に並べるので、コメント・引用符・順序を
# 落としてから比べる。
#
# 起動は Hyprland の exec-once のまま (→ config.nix)。
# 照合では fcitx5 に触らない (再起動すると wezterm の既存ウィンドウの IME が死ぬ)。
let
  check = pkgs.writeShellApplication {
    name = "strata-fcitx5-config-drift";
    runtimeInputs = with pkgs; [
      coreutils
      diffutils
      findutils
      gawk
    ];
    text = ''
      declared=${config.strata.fcitx5.declaredDir}
      user="''${XDG_CONFIG_HOME:-$HOME/.config}/fcitx5"
      # 宣言の側が無い・空なら、照合できないまま成功にせず知らせる
      # (NixOS 側の宣言が外れても、~/.config 側だけで fcitx5 は動き続けるので気づけない)。
      if [ -z "$(find -L "$declared" -type f -print -quit 2>/dev/null)" ]; then
        echo "fcitx5 の宣言が見つからない: $declared が無いか空 (strata.fcitx5 (NixOS) か strata.fcitx5 (home-manager) のどちらかが効いているか確かめる)" >&2
        exit 1
      fi

      normalize() {
        awk '
          /^[[:space:]]*(#|$)/ { next }
          /^\[.*\]$/ { section = $0; next }
          {
            i = index($0, "=")
            key = substr($0, 1, i - 1)
            value = substr($0, i + 1)
            if (value ~ /^".*"$/) value = substr(value, 2, length(value) - 2)
            print section "\t" key "=" value
          }
        ' "$1" | LC_ALL=C sort
      }

      drift=0
      while IFS= read -r rel; do
        [ -f "$user/$rel" ] || continue
        if ! out=$(diff -u --label "宣言 ($declared/$rel)" --label "実際 ($user/$rel)" \
                     <(normalize "$declared/$rel") <(normalize "$user/$rel")); then
          echo "fcitx5 の設定が宣言とずれている: $rel" >&2
          echo "$out" >&2
          drift=1
        fi
      done < <(find -L "$declared" -type f -printf '%P\n' | LC_ALL=C sort)

      if [ "$drift" -ne 0 ]; then
        echo "宣言を直す: features/fcitx5/shared.nix / 宣言に戻す: ずれたファイルを消して再ログイン" >&2
        exit 1
      fi
    '';
  };
in
{
  config = lib.mkIf config.strata.hyprland.enable {
    # 照合に失敗しても switch は止めない (設定は動いているので、知らせるだけでよい)。
    home.activation.fcitx5ConfigDrift = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ${lib.getExe check} || warnEcho "fcitx5 の設定を宣言と照合できなかった、またはずれている (上の出力を参照)"
    '';
  };
}
