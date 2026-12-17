#!/usr/bin/env bash
# Ubuntu 24.04 の VM で、README の「Ubuntu などで使う」の手順をなぞり、ログイン画面から Hyprland に入れることを確かめる。
# 打ち方: nix run .#test-ubuntu-vm -- [--rebuild-base] [--virgl] [--keep]
#   (必要な道具は flake の app が PATH に入れる。直に打つなら qemu・cloud-utils・cdrkit・openssh・imagemagick・socat・curl・git・gnutar が要る)
#
# 流れ:
#   0. 土台の image (Ubuntu の cloud image + デスクトップ版 + Nix) を ${XDG_CACHE_HOME:-~/.cache}/strata-test/base.qcow2 に作る (在れば使い回す。--rebuild-base で作り直す)
#   1. 土台の上の使い捨ての差分 (qcow2 の backing file) で VM を起こす。ssh の鍵は毎回作る使い捨て、転送は 127.0.0.1 の空きポートだけ
#   2. 手元の作業ツリーの strata (git で追跡中・未追跡のファイル。push していない変更を含む) を tar で VM へ渡す
#   3. ひな形 home から flake を作り、input の strata を渡した木に向けて switch (印が無い警告が出る)
#      → sudo strata-setup-host → もう一度 switch (警告が出ない)
#   4. GDM の自動ログインを strata-hyprland に設定 → 再起動 (きれいな起動から判定する) → tests/session/verify.sh → スクリーンショット → 止める
#
# 結果 (verify.log・スクリーンショット・switch のログ) は ${XDG_CACHE_HOME:-~/.cache}/strata-test/last/ に残す。
# 描画は既定で加速なし (-device virtio-vga。スクリーンショットは QEMU の screendump)。
# --virgl はホストの GPU (-device virtio-vga-gl -display egl-headless。screendump は使えないので VM の中で grim で撮る)。
# --keep は終わっても VM を止めずに残す (調べる用。ssh のコマンドと止め方を出す)。
set -u

rebuild_base=0 virgl=0 keep=0
for a in "$@"; do
  case "$a" in
    --rebuild-base) rebuild_base=1 ;;
    --virgl) virgl=1 ;;
    --keep) keep=1 ;;
    *) echo "使い方: run.sh [--rebuild-base] [--virgl] [--keep]" >&2; exit 2 ;;
  esac
done

repo="${STRATA_REPO:-$(git rev-parse --show-toplevel)}"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/strata-test"
last="$cache/last"
mkdir -p "$cache"
work="$(mktemp -d "$cache/run.XXXXXX")"
user=tester
qpid=""
t0=$SECONDS

say() { echo "== $(date +%H:%M:%S) $*"; }

stop_vm() {
  # 自分が起こした qemu だけを止める
  if [ -n "$qpid" ] && kill -0 "$qpid" 2>/dev/null; then
    kill "$qpid" 2>/dev/null
    for _ in $(seq 1 20); do kill -0 "$qpid" 2>/dev/null || break; sleep 0.5; done
    kill -9 "$qpid" 2>/dev/null
  fi
  qpid=""
}
cleanup() {
  if [ "$keep" -eq 1 ] && [ -n "$qpid" ]; then
    echo "VM を残した (pid $qpid)。入る: $(ssh_cmd_hint)  止める: kill $qpid; rm -rf $work"
    return
  fi
  stop_vm
  rm -rf "$work"
}
trap cleanup EXIT

port=""
free_port() {
  local p
  for _ in $(seq 1 50); do
    p=$((20000 + RANDOM % 20000))
    if ! (exec 3<>"/dev/tcp/127.0.0.1/$p") 2>/dev/null; then echo "$p"; return 0; fi
  done
  return 1
}
ssh_cmd_hint() { echo "ssh -F none -i $work/key -p $port -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null $user@127.0.0.1"; }
sshc() {
  ssh -F none -i "$work/key" -p "$port" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -o ConnectTimeout=5 -o ServerAliveInterval=30 -o LogLevel=ERROR "$user@127.0.0.1" "$@"
}
wait_ssh() {
  for _ in $(seq 1 120); do sshc true 2>/dev/null && return 0; sleep 2; done
  echo "ssh が通らない" >&2
  return 1
}

# boot <qcow2> [gfx]: 差分 (または土台の作成用の) disk で VM を起こす。ssh の鍵と空きポートを作り、seed を付ける
boot() {
  local disk="$1" gfx
  if [ "$virgl" -eq 1 ] && [ "${2:-}" != soft ]; then
    gfx=(-vga none -device virtio-vga-gl -display egl-headless,rendernode=/dev/dri/renderD128)
  else
    gfx=(-display none -vga none -device virtio-vga)
  fi
  [ -e "$work/key" ] || ssh-keygen -q -t ed25519 -N '' -C strata-test -f "$work/key"
  port="$(free_port)" || { echo "空きポートが無い" >&2; return 1; }
  # instance-id を毎回変え、cloud-init に鍵を入れ直させる
  cat > "$work/user-data" <<UD
#cloud-config
users:
  - name: $user
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
    ssh_authorized_keys:
      - $(cat "$work/key.pub")
UD
  echo "instance-id: strata-test-$RANDOM$RANDOM" > "$work/meta-data"
  cloud-localds "$work/seed.img" "$work/user-data" "$work/meta-data"
  rm -f "$work/mon.sock" "$work/qemu.pid"
  qemu-system-x86_64 -enable-kvm -cpu host -m 8192 -smp 6 "${gfx[@]}" -daemonize -pidfile "$work/qemu.pid" \
    -monitor "unix:$work/mon.sock,server,nowait" \
    -drive "file=$disk,if=virtio" -drive "file=$work/seed.img,if=virtio,format=raw" \
    -nic "user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:$port-:22" || return 1
  qpid="$(cat "$work/qemu.pid")"
  wait_ssh
}

shot() {
  local out="$1"
  if [ "$virgl" -eq 1 ]; then
    # screendump は使えない。VM の中の Hyprland に grim で撮らせる
    sshc 'bash -s' > /dev/null 2>&1 <<'SH'
. /etc/profile.d/nix.sh
export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-1
$(nix build --no-link --print-out-paths --inputs-from "path:$HOME/strata-src" nixpkgs#grim)/bin/grim /tmp/shot.png
SH
    sshc 'cat /tmp/shot.png' > "$out" 2>/dev/null
  else
    echo "screendump $work/shot.ppm" | socat - "unix-connect:$work/mon.sock" >/dev/null 2>&1
    sleep 1
    magick "$work/shot.ppm" "$out" 2>/dev/null || convert "$work/shot.ppm" "$out"
  fi
}

poweroff_vm() {
  sshc 'sudo systemctl poweroff' 2>/dev/null
  for _ in $(seq 1 60); do kill -0 "$qpid" 2>/dev/null || break; sleep 1; done
  stop_vm
}

# ---------------------------------------------------------------- 0. 土台の image
base="$cache/base.qcow2"
if [ "$rebuild_base" -eq 1 ] || [ ! -s "$base" ]; then
  say "土台の image を作る (初回は 20〜40 分)"
  img="$cache/noble-server-cloudimg-amd64.img"
  if [ ! -s "$img" ]; then
    if [ -s "$HOME/.cache/strata-spike/noble-server-cloudimg-amd64.img" ]; then
      cp "$HOME/.cache/strata-spike/noble-server-cloudimg-amd64.img" "$img"
    else
      curl -fL -o "$img.part" https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img && mv "$img.part" "$img"
    fi
  fi
  qemu-img create -q -f qcow2 -b "$img" -F qcow2 "$work/base.qcow2" 60G
  boot "$work/base.qcow2" soft || exit 1
  {
    sshc 'cloud-init status --wait >/dev/null 2>&1; sudo apt-get update -qq' &&
    sshc 'sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ubuntu-desktop-minimal >/dev/null 2>&1; test -e /usr/share/wayland-sessions/ubuntu.desktop' &&
    sshc 'curl -fsSL https://nixos.org/nix/install | sh -s -- --daemon --yes >/tmp/nix-install.log 2>&1' &&
    sshc 'echo "experimental-features = nix-command flakes" | sudo tee -a /etc/nix/nix.conf >/dev/null; sudo systemctl restart nix-daemon' &&
    # 土台に Nix が入り、flakes が有効なこと (次の回から nix を使う)
    sshc '. /etc/profile.d/nix.sh; nix --version && nix config show | grep -q "^experimental-features = .*flakes"' &&
    # 次の起動を新しい instance として扱わせる (鍵を入れ直す)。この回の鍵も消す。disk に書き切ってから止める
    sshc 'sudo cloud-init clean --logs; rm -f ~/.ssh/authorized_keys; sudo apt-get clean; sync'
  } || { echo "土台の作成に失敗した" >&2; exit 1; }
  poweroff_vm
  qemu-img convert -O qcow2 "$work/base.qcow2" "$cache/base.qcow2.part" && mv "$cache/base.qcow2.part" "$base"
  rm -f "$work/base.qcow2" "$work/key" "$work/key.pub"
  say "土台の image ができた ($(( SECONDS - t0 )) 秒)"
else
  say "土台の image を使い回す: $base"
fi

# ---------------------------------------------------------------- 1. 使い捨ての差分で起こす
say "VM を起こす"
qemu-img create -q -f qcow2 -b "$base" -F qcow2 "$work/run.qcow2"
boot "$work/run.qcow2" || exit 1
sshc 'cloud-init status --wait >/dev/null 2>&1; true'

rm -rf "$last"; mkdir -p "$last"

# ---------------------------------------------------------------- 2. 手元の作業ツリーを渡す
say "手元の作業ツリーの strata を渡す"
(
  cd "$repo" || exit 1
  # 追跡中と未追跡 (ignore されていない) のファイル。消した (追跡中で無くなった) ものは除く
  git ls-files -co --exclude-standard | while IFS= read -r f; do [ -e "$f" ] && printf '%s\n' "$f"; done
) | tar -C "$repo" -cf - -T - | sshc 'rm -rf ~/strata-src && mkdir ~/strata-src && tar -xf - -C ~/strata-src'

# ---------------------------------------------------------------- 3. ひな形 home → switch → setup-host → switch
say "ひな形 home から flake を作り、switch する (1回目。印が無い警告が出る)"
sshc 'bash -s' > "$last/prepare.log" 2>&1 <<SH || { echo "ひな形の準備に失敗した ($last/prepare.log)" >&2; tail -20 "$last/prepare.log" >&2; exit 1; }
set -eu
. /etc/profile.d/nix.sh
rm -rf ~/.dotfile && mkdir ~/.dotfile && cd ~/.dotfile
nix flake init -t path:\$HOME/strata-src#home
sed -i -e 's/username = "CHANGE-ME"/username = "$user"/' -e "s/hostName = \"CHANGE-ME\"/hostName = \"\$(hostname)\"/" -e 's/name = "CHANGE-ME"/name = "Tester"/' -e 's/email = "CHANGE-ME"/email = "tester@example.invalid"/' den/home.nix
# 組は cli (ひな形の既定) に desktop-hyprland を足す (Hyprland のデスクトップ)
sed -i -e 's/^\( *\)# strata.desktop-hyprland /\1strata.desktop-hyprland /' den/home.nix
grep -qE '^[^#]*strata.desktop-hyprland' den/home.nix
if grep -E '^[^#]*CHANGE-ME' den/home.nix; then echo "CHANGE-ME が残っている"; exit 1; fi
nix flake lock --override-input strata path:\$HOME/strata-src
SH
cat > "$work/switch.sh" <<'SH'
. /etc/profile.d/nix.sh
cd ~/.dotfile
# ユーザのセッションの D-Bus (dconf の設定先) を用意する
dbus-run-session -- nix run .#switch -- -b backup 2>&1
echo "switch rc=$?"
SH
sshc 'bash -s' < "$work/switch.sh" > "$last/switch1.log" 2>&1
grep -q 'switch rc=0' "$last/switch1.log" || { echo "1回目の switch が失敗した ($last/switch1.log)" >&2; tail -30 "$last/switch1.log" >&2; exit 1; }
grep -q 'OS の側の印が無い' "$last/switch1.log" || { echo "1回目の switch で、印が無い警告が出なかった" >&2; exit 1; }

say "sudo strata-setup-host"
# sudo の secure_path は home の bin を知らないので、README の「sudo が見つけないとき」と同じ絶対パスで打つ
sshc 'sudo "$HOME/.local/state/home-manager/gcroots/current-home/home-path/bin/strata-setup-host"' > "$last/setup-host.log" 2>&1 \
  || { echo "strata-setup-host が失敗した ($last/setup-host.log)" >&2; tail -20 "$last/setup-host.log" >&2; exit 1; }

say "2回目の switch (警告が出ない)"
sshc 'bash -s' < "$work/switch.sh" > "$last/switch2.log" 2>&1
grep -q 'switch rc=0' "$last/switch2.log" || { echo "2回目の switch が失敗した ($last/switch2.log)" >&2; exit 1; }
if grep -q 'OS の側の' "$last/switch2.log"; then echo "2回目の switch でも OS の側の警告が出た ($last/switch2.log)" >&2; exit 1; fi

# ---------------------------------------------------------------- 4. 自動ログイン → 再起動 → 判定
say "GDM の自動ログインを strata-hyprland に設定して再起動する"
sshc 'bash -s' > "$last/autologin.log" 2>&1 <<SH || { echo "自動ログインの設定に失敗した" >&2; exit 1; }
set -eu
sudo tee /etc/gdm3/custom.conf >/dev/null <<'CONF'
[daemon]
AutomaticLoginEnable=true
AutomaticLogin=$user
CONF
sudo mkdir -p /var/lib/AccountsService/users
sudo tee /var/lib/AccountsService/users/$user >/dev/null <<'CONF'
[User]
Session=strata-hyprland
SystemAccount=false
CONF
SH
boot_id="$(sshc 'cat /proc/sys/kernel/random/boot_id')"
sshc 'sudo systemctl reboot' 2>/dev/null
sleep 10
for _ in $(seq 1 90); do
  new="$(sshc "cat /proc/sys/kernel/random/boot_id" 2>/dev/null)" && [ -n "$new" ] && [ "$new" != "$boot_id" ] && break
  sleep 2
done
sshc true || { echo "再起動後に ssh が通らない" >&2; exit 1; }

say "Hyprland が立つのを待つ"
up=0
for _ in $(seq 1 120); do
  if sshc "pgrep -u $user -f '[H]yprland --watchdog'" >/dev/null 2>&1; then up=1; break; fi
  sleep 2
done
if [ "$up" -ne 1 ]; then
  shot "$last/screenshot-no-hyprland.png"
  echo "Hyprland が立たなかった (GNOME に落ちた可能性。画面: $last/screenshot-no-hyprland.png)" >&2
  sshc 'journalctl -b -u gdm3 --no-pager | tail -30' >&2
  exit 1
fi
sleep 15

say "判定 (tests/session/verify.sh)"
# 実機で打つのと同じ入口 (apps.verify-session。wtype と zenity を連れてくる)。nix が作る経過は別のログへ
sshc '. /etc/profile.d/nix.sh; nix run "path:$HOME/strata-src#verify-session"' > "$last/verify.log" 2> "$last/verify-stderr.log"
verify_rc=$?
cat "$last/verify.log"
shot "$last/screenshot.png"
say "スクリーンショット: $last/screenshot.png"

if [ "$keep" -ne 1 ]; then poweroff_vm; fi

echo
echo "================ 結果 ================"
if [ "$verify_rc" -eq 0 ]; then echo "通った"; else echo "落ちた (verify.sh に否の項目)"; fi
echo "かかった時間: $(( SECONDS - t0 )) 秒"
echo "ログとスクリーンショット: $last/"
exit "$verify_rc"
