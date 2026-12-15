# waybar の pulseaudio モジュール (右クリック) から呼ばれる音声出力先の切り替え。
#
# 一覧は毎回 pw-dump から作り直す。接続中だけ存在するシンクがあり、
# 静的なリストでは選べないため。
#
# pactl -f json は使わない。node.description に非 ASCII が入ると
# "Invalid non-ASCII character" を吐いて description を (null) に潰すので、
# 日本語名の付いたデバイスが全部同じ表示になって区別できなくなる。

dump=$(pw-dump)
sinks=$(printf '%s' "$dump" | jq -r '
  .[]
  | select(.type == "PipeWire:Interface:Node")
  | .info.props
  | select(.["media.class"] == "Audio/Sink")
  # マルチチャンネルの pro-audio 生シンクは選んでも左右が鳴らないことがあるので、
  # 切り出した仮想シンクを使うために一覧から外す。
  | select((.["node.name"] | test("\\.pro-output-")) | not)
  | [.["node.name"], (.["node.description"] // .["node.name"])]
  | @tsv')

[ -n "$sinks" ] || exit 0

mapfile -t names < <(printf '%s\n' "$sinks" | cut -f1)
mapfile -t descs < <(printf '%s\n' "$sinks" | cut -f2-)

current=$(pactl get-default-sink)

menu=""
for i in "${!names[@]}"; do
  if [ "${names[i]}" = "$current" ]; then
    menu+="󰄬 ${descs[i]}"$'\n'
  else
    menu+="  ${descs[i]}"$'\n'
  fi
done

# -format i で表示文字列ではなく行番号を受け取る。説明文をキーに逆引きすると
# 先頭のマーカー分ずれるうえ、同名デバイスが 2 つあると突き合わせできない。
# 引数はそのまま rofi に渡す (waybar 側で表示位置を指定するため)。
# 項目にアイコンは無いので -no-show-icons で空のアイコン枠を消す。
# 行数と mode-switcher を外す理由は powermenu.sh と同じ。
lines=$((${#names[@]} < 8 ? ${#names[@]} : 8))
index=$(printf '%s' "$menu" | rofi -dmenu -i -no-custom -no-show-icons -format i -l "$lines" -p "Output" \
  -theme-str 'panel { children: [ "inputbar", "message", "listview" ]; }' "$@") || exit 0
[ -n "$index" ] || exit 0

target="${names[index]}"
pactl set-default-sink "$target"

# 既存の再生ストリームも連れていく。既定シンクの変更が効くのは新規ストリームだけで、
# これが無いと「切り替えたのに今鳴っている音は元のまま」になる。
while read -r id _; do
  pactl move-sink-input "$id" "$target" || true
done < <(pactl list short sink-inputs)
