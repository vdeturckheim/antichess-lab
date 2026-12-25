#!/usr/bin/env bash
# Lightweight public-table check of every diagram in the ordered lookup.
set -euo pipefail
cd "$(dirname "$0")/../../.."
src=bench/pawn/captures
d=build/cross-check
for suffix in "" 6; do
  (cd "$d/tables$suffix"; md5sum -c "../manifest$suffix.md5" >/dev/null)
done
(cd "$d/mixed"; md5sum -c ../mixed.md5 >/dev/null)
export CARGO_TARGET_DIR="$d/target"
awk -F, -f "$src/ordered.awk" "$src/small.csv" "$src/five.csv" "$src/six.csv" "$src/mixed.csv" | cmp - "$src/ordered.csv"
cargo run --release --locked --manifest-path "$src/Cargo.toml" --bin six-alike -- \
  "$d/tables" "$d/tables6" "$d/mixed" "$src/ordered.csv"
