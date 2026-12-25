#!/usr/bin/env bash
# From repository root. Pass the Atlas 2 directory and all 350 Atlas 5 files.
set -euo pipefail
r=bench/pawn/captures/wdl
d=build/ternary
mkdir -p "$d"
export CARGO_TARGET_DIR=build/cross-check/target
(cd build/cross-check/tables;md5sum -c --status ../manifest.md5)
cargo run --locked --release --bin pair-wdl --manifest-path "$r/../Cargo.toml" \
  -- build/cross-check/tables >"$d/recount.csv"
cmp "$r/results.csv" "$d/recount.csv"
awk -f "$r/stats.awk" "$d/recount.csv" |cmp - "$r/draws.csv"
awk -f "$r/needed.awk" "$d/recount.csv" |cmp - "$r/needed.csv"
bash "$r/auth.sh" "$2" >"$d/verified.txt"
rustc -O --edition 2024 "$r/check.rs" -o "$d/check"
"$d/check" "$d/recount.csv" "$1" "$2"
