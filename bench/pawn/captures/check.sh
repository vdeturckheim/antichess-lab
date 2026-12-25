#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
src=bench/pawn/captures
out=build/cross-check
mkdir -p "$out"
cut -d, -f1-4 "$src/small.csv" | cmp - "$src/pairs.csv"
rustc -O --edition 2024 "$src/reverse.rs" -o "$out/reverse"
"$out/reverse" "${1:-compact}" "$src/capture.csv" "$src/pairs.csv"
if [[ ${2:-} == --forward ]]; then
  (cd "$out/tables" && md5sum -c ../manifest.md5 >../capture-checks.txt)
  test "$(wc -l < "$out/capture-checks.txt")" -eq 1260
  CARGO_TARGET_DIR="$out/target" cargo run --release --locked \
    --manifest-path "$src/Cargo.toml" -- "$out/tables" "$out/pairs.csv" >"$out/capture.csv"
  cmp "$out/capture.csv" "$src/capture.csv"
  cmp "$out/pairs.csv" "$src/pairs.csv"
fi
