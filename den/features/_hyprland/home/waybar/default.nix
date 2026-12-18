{
  config,
  lib,
  pkgs,
  ...
}:

let
  rofi = config.programs.rofi.finalPackage;

  # rofi の既定位置は画面中央 (rofi/theme.rasi)。waybar からマウスで開くときは
  # 押したモジュールの側の上隅に出して、ポインタの移動を減らす。
  # rofi の window は画面全体を覆う透明な layer で、見える箱 (panel) は周りの
  # spacer で位置が決まる。上隅に寄せるには、寄せる側の spacer を外す。
  rofiNearWest = ''-theme-str 'mainbox { children: [ "column", "spacer-right" ]; } column { children: [ "panel", "spacer-bottom" ]; }' '';
  rofiNearEast = ''-theme-str 'mainbox { children: [ "spacer-left", "column" ]; } column { width: 480px; children: [ "panel", "spacer-bottom" ]; }' '';

  # 設定の実体は同ディレクトリの powermenu.sh。
  # Nix の '' 文字列に埋め込むとシンタックスハイライトも shellcheck も
  # 効かないため、素のスクリプトとして置いてここから参照するだけにする。
  powermenu = pkgs.writeShellApplication {
    name = "waybar-powermenu";
    runtimeInputs = [
      rofi
      config.wayland.windowManager.hyprland.finalPackage # hyprctl
      pkgs.systemd # systemctl
    ];
    text = builtins.readFile ./powermenu.sh;
  };

  sinkMenu = pkgs.writeShellApplication {
    name = "waybar-sink-menu";
    runtimeInputs = [
      rofi
      pkgs.pipewire # pw-dump
      pkgs.jq
      pkgs.pulseaudio # pactl
    ];
    text = builtins.readFile ./sink-menu.sh;
  };

  # 設定用の GUI は waybar.service の cgroup から切り離して開く。
  # そのままだと waybar の再起動 (home-manager switch) に巻き込まれて閉じる
  # (rofi の run-command と同じ。→ rofi/default.nix)。
  detach = "${pkgs.systemd}/bin/systemd-run --user --scope --collect --quiet --";

  # CPU・メモリのクリックで btop を浮かせて開く。もう一度押すと閉じる。
  # 固定のユニット名にして、開いていれば stop、無ければ (stop が失敗して) 起動する。
  # --collect で終了後にユニットが消えるので、btop を q で閉じても次は起動側に倒れる。
  # class は Hyprland の windowrule で浮かせるための目印 (→ ../config.nix)。
  sysmon = "${pkgs.systemd}/bin/systemctl --user stop strata-sysmon.service 2>/dev/null || ${pkgs.systemd}/bin/systemd-run --user --collect --quiet --unit=strata-sysmon --description='btop (waybar から起動)' ${pkgs.wezterm}/bin/wezterm start --always-new-process --class strata-sysmon -- ${pkgs.btop}/bin/btop";
in
{
  config = {
    programs.waybar = {
      enable = true;
      # Hyprland の exec-once ではなく systemd ユーザユニットで起動する。
      # exec-once 起動だと waybar が一度落ちたら再ログインまで戻らず、stderr の
      # 行き先も無いので落ちた理由が残らない。ユニットなら Restart=on-failure で
      # 復帰し、home-manager switch でも確実に再起動され、ログは
      # `journalctl --user -u waybar` で読める。
      #
      # 紐づけ先は graphical-session.target ではなく hyprland-session.target。
      # 前者は一度上がると Hyprland を抜けても active のままで
      # (BindsTo を張っている hyprland-session / gnome-session 側が止まっても
      # graphical-session 自体は止まらない)、再ログインしても状態が変わらない。
      # WantedBy= はターゲットが start するときにしか効かないので、waybar は
      # Wayland ソケットを失って落ちたきり二度と上がってこない
      # (Restart=on-failure が数回空振りして start limit に当たり failed のまま)。
      # hyprland-session.target なら Hyprland 自身が起動時に
      # `systemctl --user stop → start` で毎回張り直す
      # (home-manager の hyprland モジュールが exec-once に仕込む) ので、
      # セッションを抜けて入り直すたびに waybar も付いてくる。
      systemd = {
        enable = true;
        # 26.05 で target (単数・文字列) は targets (複数・リスト) になった。
        targets = [ "hyprland-session.target" ];
      };
      # CSS の実体は同ディレクトリの style.css。上に重ねる側の足す分 (strata.hyprland.waybarExtraStyle) があるときだけ、style.css の末尾に足した文字列にする
      style =
        if config.strata.hyprland.waybarExtraStyle == "" then
          ./style.css
        else
          builtins.readFile ./style.css + config.strata.hyprland.waybarExtraStyle;
      # 設定は属性の形 (mainBar) で書く。リストの形だと、上に重ねる側が同じバーの設定を足せない (リストは別のバーが増える)。
      # waybar の設定ファイルは home-manager が属性の値を並べて同じ JSON にする。
      settings.mainBar = {
          "layer" = "top";
          "position" = "top";
          # mpd / custom/cava-internal / backlight は載せない。
          # mpd サーバも cava も未導入で、/sys/class/backlight も空のデスクトップ機。
          # 存在しないものを指すモジュールは、黙って無反応なクリック領域になるだけ。
          modules-left = [
            "custom/launcher"
            "hyprland/workspaces"
          ];
          modules-center = [
            "clock"
          ];
          modules-right = lib.mkMerge [
            (lib.mkBefore [
            "pulseaudio"
            # システムの監視はひとまとまりに置く。どれを押しても btop が開く (→ sysmon)。
            "memory"
            "cpu"
            "temperature"
            "network"
            ])
            # 前の塊は lib.mkBefore、末尾の 2 つは lib.mkAfter。上に重ねる側が、既定の順 (1000) で足したモジュールが network と powermenu の間に入る
            (lib.mkAfter [
            "custom/powermenu"
            "tray"
            ])
          ];
          # on-click のコマンドは絶対パスで書く。waybar は /bin/sh -c で起動するため
          # PATH に依存すると、名前が変わったり未導入だったときに無反応になるだけで
          # エラーも出ない (rofi2 / default_wall / wallpaper_random がその状態だった)。
          "custom/launcher" = {
            "format" = " ";
            "on-click" = "pkill rofi || ${rofi}/bin/rofi -show drun ${rofiNearWest}";
            "tooltip" = false;
          };
          # ボタンのクリックでそのワークスペースへ移る (waybar の既定動作)。
          # style.css の #workspaces はモジュール未掲載のまま宙に浮いていた。
          "hyprland/workspaces" = {
            "format" = "{id}";
            "sort-by-number" = true;
          };
          "pulseaudio" = {
            "scroll-step" = 1;
            "format" = "{icon} {volume}%";
            "format-muted" = "󰖁 Muted";
            # Nerd Font の私用領域の文字は編集の途中で落ちて空文字になりやすい
            # (c4a6248 で U+F026-F028 が消えた)。中身は U+F057F / F0580 / F057E。
            "format-icons" = {
              "default" = [
                "󰕿"
                "󰖀"
                "󰕾"
              ];
            };
            "on-click" = "${pkgs.pamixer}/bin/pamixer -t";
            # 右クリックで出力先を選ぶ。接続中だけ現れるシンクもあるので、
            # GUI ミキサ (未導入) を開くより都度選べる方が早い。
            "on-click-right" = "pkill rofi || ${sinkMenu}/bin/waybar-sink-menu ${rofiNearEast}";
            "tooltip" = false;
          };
          "clock" = {
            "interval" = 1;
            # 曜日を日本語にするため locale を明示する (%a → 水)。locale を効かせるには
            # 書式に L が要る (std::format の仕様。waybar のカレンダーも {:L%a} と書く)。
            "locale" = "ja_JP.UTF-8";
            "format" = "{:L%H:%M  %m/%d(%a)}";
            "tooltip" = true;
            # `{=...}` は arg-id として不正で、waybar が毎秒
            # "clock: format error: invalid arg-id in format string" を吐いていた。
            "tooltip-format" = "{:L%Y年%m月%d日(%a)}\n<tt>{calendar}</tt>";
          };
          # CPU とメモリは傾向が分かれば足りるので 1 秒ごとから落とす。
          "memory" = {
            "interval" = 5;
            "format" = "󰻠 {percentage}%";
            "states" = {
              "warning" = 85;
            };
            "tooltip-format" = "{used:0.1f} / {total:0.1f} GiB\nswap {swapUsed:0.1f} / {swapTotal:0.1f} GiB";
            "on-click" = sysmon;
          };
          "cpu" = {
            "interval" = 5;
            "format" = "󰍛 {usage}%";
            "tooltip-format" = "load {load}  {avg_frequency} GHz";
            "on-click" = sysmon;
          };
          "temperature" = {
            "input-filename" = "temp1_input";
            "critical-threshold" = 85;
            "format" = "󰔏 {temperatureC}°C";
            "on-click" = sysmon;
          };
          "network" = {
            "format-disconnected" = "󰯡";
            "format-ethernet" = "󰒢";
            "format-linked" = "󰖪";
            "format-wifi" = "󰖩";
            # バーにはアイコンだけ出し、接続先・アドレス・速度は tooltip で見る。
            # 速度は interval 秒ごとの平均なので、1 秒ごとに更新する必要は無い。
            "interval" = 5;
            "tooltip" = true;
            "tooltip-format-ethernet" =
              "{ifname}  {ipaddr}/{cidr}\n↓ {bandwidthDownBytes}  ↑ {bandwidthUpBytes}";
            "tooltip-format-wifi" =
              "{essid} ({signalStrength}%)  {ipaddr}/{cidr}\n↓ {bandwidthDownBytes}  ↑ {bandwidthUpBytes}";
            "tooltip-format-linked" = "{ifname}: IP アドレス無し";
            "tooltip-format-disconnected" = "未接続";
            "on-click" = "${detach} ${pkgs.networkmanagerapplet}/bin/nm-connection-editor";
          };
          "custom/powermenu" = {
            "format" = "";
            "on-click" = "pkill rofi || ${powermenu}/bin/waybar-powermenu ${rofiNearEast}";
            "tooltip" = false;
          };
          "tray" = {
            "icon-size" = 15;
            "spacing" = 5;
          };
        };
    };
  };
}
