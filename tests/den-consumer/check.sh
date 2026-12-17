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

# 機械: 使う側の機械 = strata の den の例 = 今の mkHost の例 (example-host)
c_host="$(drv "${ov[@]}" "$host#nixosConfigurations.example-host-den.config.system.build.toplevel.drvPath")"
s_host="$(drv "$self#nixosConfigurations.example-host-den.config.system.build.toplevel.drvPath")"
l_host="$(drv "$self#nixosConfigurations.example-host.config.system.build.toplevel.drvPath")"
same "機械 (使う側 と strata の den の例)" "$c_host" "$s_host"
same "機械 (使う側 と 今の mkHost の例)" "$c_host" "$l_host"

# home: 使う側の home = strata の den の例 (今の mkHome の例との比べは、strata の検査 den-matches-legacy-home が持つ)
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

exit "$fail"
