{
  config,
  lib,
  pkgs,
  ...
}:
{
  config = lib.mkIf config.strata.hyprland.enable {
    programs.rofi = {
      enable = true;
      # かつての pkgs.rofi は X11 専用で、XWayland 越しに動いていた。その構成では
      # rofi が Hyprland のフォーカスを保持せず (`hyprctl activewindow` は
      # 背後のウィンドウを指したまま)、WM_PROTOCOLS に WM_DELETE_WINDOW も
      # 出さないため、コンポジタ側から閉じる手段が無かった。そのため
      # rofi-wayland を明示していたが、26.05 で本家に統合されて pkgs.rofi が
      # Wayland ネイティブになったので、指定そのものが不要になった。
      terminal = "${pkgs.kitty}/bin/kitty";
      # テーマの実体は同ディレクトリの theme.rasi だけ。以前はこれと別に
      # home.file で ~/.config/rofi/theme.rasi を直書きしており、そちらが
      # ~/.local/share/rofi/themes/ に置かれるこのファイルを隠していた。
      theme = ./theme.rasi;

      extraConfig = {
        # rofi は layer-shell サーフェスなので `killactive` の対象外で、
        # $mainMod, C は背後のウィンドウを閉じてしまっていた。global-kb は
        # zwp_keyboard_shortcuts_inhibit で表示中だけコンポジタのバインドを
        # 止めさせ、Super+c を rofi 自身に届ける (Wayland バックエンド限定の機能)。
        # 代償として rofi 表示中はワークスペース切り替え等も効かなくなる。
        global-kb = true;
        # 既定値 (Escape,Control+g,Control+bracketleft) を潰さないよう足す。
        # MousePrimary は箱の外をクリックして閉じるため (theme.rasi の冒頭を参照)。
        # マウスの割り当てはスコープの高い順 (mode-switcher → 入力欄 → 項目 → …
        # → GLOBAL) に試されるので、項目・入力欄・モード切り替えの上のクリックは
        # 従来どおりで、どれにも当たらなかったクリックだけがここに落ちる。
        kb-cancel = "Escape,Control+g,Control+bracketleft,Super+c,MousePrimary";
        # 起動したアプリを rofi の親の cgroup から切り離し、アプリごとの scope に置く。
        # waybar のランチャーから開くと rofi ごと waybar.service の中に入り、
        # waybar の再起動やクラッシュ (KillMode=mixed) で Discord 等が巻き添えで
        # 落ちていた。drun / run はどちらも run-command を通り、端末アプリだけ
        # run-shell-command を通る。
        run-command = "${pkgs.systemd}/bin/systemd-run --user --scope --collect --quiet -- {cmd}";
        run-shell-command = "${pkgs.systemd}/bin/systemd-run --user --scope --collect --quiet -- {terminal} -e {cmd}";
      };
    };
  };
}
