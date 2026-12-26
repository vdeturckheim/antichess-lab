#!/usr/bin/env bash
set -euo pipefail
d=build/c4root
s=bench/hard-search
c++ -O3 -std=c++23 "$s/import.cpp" -o "$d/import"
c++ -O3 -std=c++23 -mcpu=native -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE "$s/discount.cpp" -o "$d/shared"
awk -F'\t' '$3!="-"&&!seen[$3]++{print $3"\t"$2}' "$d/base/pool" >"$d/manifest"
"$d/import" 24 "$d/white.bin" white <"$d/manifest"
awk -F'\t' '{f="build/frontier/c4tri/"NR".json";if((getline line < f)==1){print f"\t"$2;exit};close(f)}' "$d/three" >"$d/black"
"$d/import" 17 "$d/black.bin" <"$d/black"
for color in white black;do
  if [[ $color == white ]];then file=manifest;other=black;else file=black;other=white;fi
  fen=$(head -1 "$d/$file"|cut -f2)
  export TARGET_COLOR=$color
  POOL=$d/$color.bin "$d/shared" 100 12 6 1 "$d/test.json" <<<"$fen" >"$d/test.csv"
  "$d/check" "$fen" "$d/test.json" |cmp - <(cut -d, -f1,2 "$d/test.csv")
  if POOL=$d/$other.bin "$d/shared" 100 12 6 1 "$d/bad.json" <<<"$fen";then exit 1;fi
done
export COMPACT=$d/shared TARGET_COLOR=white MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=105 DISCOUNT=1 POOL=$d/white.bin
bash bench/frontier/deep.sh c4shared 95000000 8 6 1 "$d/base/focus"
