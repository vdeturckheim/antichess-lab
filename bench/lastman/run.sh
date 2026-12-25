#!/usr/bin/env bash
set -euo pipefail
r=bench/lastman
d=build/lastman
mkdir -p "$d"
c++ -std=c++23 -O3 "$r/envelope.cpp" -o "$d/envelope"
c++ -std=c++23 -O3 "$r/center.cpp" -o "$d/center"
"$d/envelope" |cmp - "$r/limits.csv"
"$d/center" >"$d/miss" 2>"$d/sites.csv"
cmp "$d/sites.csv" "$r/sites.csv"
awk -f "$r/count.awk" "$d/miss" |cmp - "$r/counts.csv"
cargo build --release --locked --manifest-path "$r/Cargo.toml" --target-dir "$d"
"$d/release/check"
"$d/release/check" center |cmp - "$d/miss"
sha256sum "$d/miss" |cmp - "$r/miss.sha256"
