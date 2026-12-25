#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C DECISIVE=1
r=bench/pawn/captures/wdl
d=build/ternary
export PAIR_EXTRA="$d/extra"
awk -F, 'NR==FNR{wanted[$1,$2]=1;next} ($1,$2) in wanted' "$r/needed.csv" "$d"/dec/*.csv |
  sort -u | "$d/target/release/pair-prefix" build/cross-check >"$d/combined.txt" 2>"$d/verify.log"
echo 'mask_a,mask_b,left_wins,right_wins,fen' >"$d/exact.csv"
grep , "$d/combined.txt" >>"$d/exact.csv"
grep -v , "$d/combined.txt" >"$d/exact.uci"
comm -23 <(sort "$r/needed.csv") <(cut -d, -f1,2 "$d/exact.csv"|sort -u) >"$d/open.csv"
cmp "$d/exact.csv" "$r/exact.csv"
gzip -dc "$r/exact.uci.gz"|cmp - "$d/exact.uci"
cmp "$r/open.csv" "$d/open.csv"
