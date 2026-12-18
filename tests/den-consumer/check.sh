#!/usr/bin/env bash
# 使う側の見本 (tests/den-consumer/{host,home}) を、この作業ツリーの strata に向けて評価し、
# strata の例 (den/example.nix) と同じ drvPath になることを確かめる。ビルドはしない (評価だけ)。
#   使い方: bash tests/den-consumer/check.sh
# 別の flake から strata を読む形なので、nix flake check の中ではなく、このスクリプトで確かめる (CI でも打てる)。
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"

ov=(--override-input strata "path:$root" --no-write-lock-file)
fail=0

drv() { nix eval --raw "$@" 2>/dev/null; }
same() { # 説明 a b
  if [ -n "$2" ] && [ "$2" = "$3" ]; then
    echo "同じ: $1 ($2)"
  else
    echo "違う: $1"
    echo "  使う側: $2"
    echo "  strata: $3"
    fail=1
  fi
}

host="path:$root/tests/den-consumer/host"
home="path:$root/tests/den-consumer/home"
self="path:$root"

# 機械: 使う側の機械 = strata の den の例
c_host="$(drv "${ov[@]}" "$host#nixosConfigurations.example-host-den.config.system.build.toplevel.drvPath")"
s_host="$(drv "$self#nixosConfigurations.example-host-den.config.system.build.toplevel.drvPath")"
same "機械 (使う側 と strata の den の例)" "$c_host" "$s_host"

# home: 使う側の home = strata の den の例
for pair in "example-user@example-host-den" "example-user@example-ubuntu"; do
  c="$(drv "${ov[@]}" "$home#homeConfigurations.\"$pair\".activationPackage.drvPath")"
  s="$(drv "$self#homeConfigurations.\"$pair\".activationPackage.drvPath")"
  same "home $pair (使う側 と strata の den の例)" "$c" "$s"
done

# 約束: 機械の印に hyprland が載り、home が hyprland を求める
features="$(nix eval --raw "${ov[@]}" "$host#nixosConfigurations.example-host-den.config.environment.etc.\"strata/host.json\".text" 2>/dev/null | jq -c .features)"
requires="$(nix eval --json "${ov[@]}" "$home#homeConfigurations.\"example-user@example-host-den\".config.strata.host.requires" 2>/dev/null)"
[ "$features" = '["hyprland"]' ] && echo "同じ: 機械の印の features = $features" || { echo "違う: 機械の印の features = $features"; fail=1; }
[ "$requires" = '["hyprland"]' ] && echo "同じ: home の requires = $requires" || { echo "違う: home の requires = $requires"; fail=1; }

# 使う側だけの私的な機能 (mine.greeting): 足した home にだけ環境変数が載る
greet="$(nix eval --raw "${ov[@]}" "$home#homeConfigurations.\"example-user@example-private\".config.home.sessionVariables.EXAMPLE_GREETING" 2>/dev/null || true)"
[ "$greet" = "hello" ] && echo "同じ: 私的な機能の環境変数 EXAMPLE_GREETING = $greet" || { echo "違う: 私的な機能の環境変数 = '$greet'"; fail=1; }
none="$(nix eval --raw "${ov[@]}" "$home#homeConfigurations.\"example-user@example-host-den\".config.home.sessionVariables.EXAMPLE_GREETING" 2>/dev/null || true)"
[ -z "$none" ] && echo "同じ: 私的な機能を足していない home には載らない" || { echo "違う: 足していない home に載った ($none)"; fail=1; }

# --- 作法の道具 (形の検査・届き方の検査・ひな形) を、使う側の namespace mine で使う ---
sys=x86_64-linux
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
build_ok() { # 説明 flake-ref...
  local desc="$1"
  shift
  if nix build --no-link "${ov[@]}" "$@" >/dev/null 2>"$tmp/build.err"; then
    echo "同じ: $desc が通る"
  else
    echo "違う: $desc が落ちた"
    sed 's/^/  /' "$tmp/build.err"
    fail=1
  fi
}
build_ok "機械の flake の形の検査・届き方の検査" "$host#checks.$sys.den-shape" "$host#checks.$sys.den-reach"
build_ok "home の flake の形の検査・届き方の検査・届き方の一覧 (docs/den-reach.md) が最新" \
  "$home#checks.$sys.den-shape" "$home#checks.$sys.den-reach" "$home#checks.$sys.den-reach-up-to-date"

# ひな形: 一時の写しの上で new-feature を打ち、できたファイルが検査を通る (使う側の namespace mine。置き場は modules/)
cp -r "$root/tests/den-consumer/home" "$tmp/home"

# nix run .#switch (denModules.default が出す入口): $USER@$(hostname) の出力が無いと、ある出力名の一覧を出して止まる。
# 評価できるよう、写しの lock を作る (strata は作業ツリー)
(cd "$tmp/home" && nix flake lock --override-input strata "path:$root" >/dev/null 2>&1) || true
sw_out="$(USER=nobody-such nix run "path:$tmp/home#switch" -- --help 2>&1 || true)"
case "$sw_out" in
  *"example-user@example-host-den"*"example-user@example-ubuntu"*) echo "同じ: switch は、出力が無いときにある出力名の一覧を出す" ;;
  *) echo "違う: switch が出力名の一覧を出さなかった"; echo "$sw_out" | sed "s/^/  /"; fail=1 ;;
esac
(cd "$tmp/home" && nix run "${ov[@]}" "path:$tmp/home#new-feature" -- zz-sample --home >/dev/null 2>&1) || true
if [ -f "$tmp/home/modules/features/zz-sample.nix" ]; then
  echo "同じ: new-feature が modules/features/zz-sample.nix を作った"
else
  echo "違う: new-feature がファイルを作らなかった"
  fail=1
fi
build_ok "ひな形で作った機能が形の検査・届き方の検査を通る" "path:$tmp/home#checks.$sys.den-shape" "path:$tmp/home#checks.$sys.den-reach"

# 決まりを外した機能を足すと、使う側でも形の検査が落ちる (specialArgs)
printf '{ mine.zz-bad.homeManager = { specialArgs = { }; }; }\n' >"$tmp/home/modules/features/zz-bad.nix"
if nix build --no-link "${ov[@]}" "path:$tmp/home#checks.$sys.den-shape" >/dev/null 2>"$tmp/build.err"; then
  echo "違う: 決まりを外した機能 (specialArgs) を足しても形の検査が通った"
  fail=1
elif grep -q "\[specialArgs\]" "$tmp/build.err"; then
  echo "同じ: 決まりを外した機能 (specialArgs) は、使う側でも形の検査が落とす"
else
  echo "違う: 形の検査が落ちたが、理由が違う"
  sed 's/^/  /' "$tmp/build.err"
  fail=1
fi

exit "$fail"
