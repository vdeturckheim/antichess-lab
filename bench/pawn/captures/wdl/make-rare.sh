#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
r=bench/pawn/captures/wdl
d=build/ternary
cargo build --release --locked --manifest-path "$r/../Cargo.toml" --bin pair-prefix --target-dir "$d/target"
awk -f "$r/rare.awk" "$r/open.csv" "$d/six.csv" | sort -u | DECISIVE=1 PAIR_ALL="$d/all" "$d/target/release/pair-prefix" build/cross-check >"$d/rare.txt"
head -1 "$r/exact.csv" >"$d/rare.csv"
grep , "$d/rare.txt" >>"$d/rare.csv"
grep -v , "$d/rare.txt" |gzip -nc >"$d/rare.uci.gz"
