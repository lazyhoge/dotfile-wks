#!/usr/bin/env bash
# flake の検査 (checks) を、1 つずつ別のプロセスで走らせる。
#   使い方: bash tests/run-checks.sh [検査の名前 …]   (名前を省くと全部)
# `nix flake check` は全部の検査を 1 つのプロセスで評価するので、機械・home の評価が積み上がってメモリを使う
# (48 個の検査で約 18GB)。メモリの少ない機械 (CI の実行機は 16GB) では、これで 1 つずつ走らせる。
# 手元でメモリが足りるなら `nix flake check` でよい (中身は同じ)。
set -uo pipefail
cd "$(dirname "$0")/.."

system="$(nix eval --raw --impure --expr builtins.currentSystem)"
if [ "$#" -gt 0 ]; then
  names=("$@")
else
  read -r -a names <<<"$(nix eval --raw ".#checks.$system" --apply 'c: builtins.concatStringsSep " " (builtins.attrNames c)')"
fi
if [ "${#names[@]}" -eq 0 ]; then
  echo "検査が 1 つも無い (評価に失敗した?)" >&2
  exit 1
fi

failed=()
for c in "${names[@]}"; do
  echo "== $c"
  nix build --no-link -L ".#checks.$system.$c" || failed+=("$c")
done

echo "検査 ${#names[@]} 個のうち、落ちたもの ${#failed[@]} 個"
if [ "${#failed[@]}" -gt 0 ]; then
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
