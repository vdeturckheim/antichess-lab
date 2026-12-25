#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
src=bench/pawn/captures
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
CARGO_TARGET_DIR=build/cross-check/target cargo run --locked --release \
  --manifest-path "$src/Cargo.toml" --bin ten >"$d/ten.tsv"
cmp "$src/ten.tsv" "$d/ten.tsv"
"${CXX:-c++}" -O3 -std=c++23 tests/replay.cpp -o "$d/replay"
while IFS=$'\t' read -r move depth fen json;do
  printf '%s\n' "$json" >"$d/proof.json"
  printf '%s %s plies ' "$move" "$depth"
  "$d/replay" "$fen" "$d/proof.json"
  printf '{"outcome":"win","children":[{"move":"%s","proof":%s}]}\n' "$move" "$json" >"$d/root.json"
  "$d/replay" '8/8/8/8/8/N7/1p6/QNQN4 b - - 0 1' "$d/root.json" >/dev/null
done < "$src/ten.tsv"
