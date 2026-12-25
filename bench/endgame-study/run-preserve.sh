#!/usr/bin/env bash
# After the clock tables have been prepared, check every high-rank root.
set -euo pipefail
export LC_ALL=C
out=${PRESERVE_DIR:-build/clock-preserve}
mkdir -p "$out"
c++ -O3 -std=c++20 bench/endgame-study/preserve.cpp -o "$out/preserve"
for dir in "$@"; do
  for row in "$dir"/results/*.raw; do
    name=${row##*/}
    name=${name%.raw}
    if ! awk -F, '$6+0>144{hit=1}END{exit !hit}' "$row"; then continue; fi
    rank="$dir/ranks/$name.i16"
    digest=$(cat "$dir/results/$name.sha256")
    printf '%s  %s\n' "$digest" "$rank" | sha256sum --check --status
    "$out/preserve" "$name" "$rank" >"$out/$name.csv.tmp"
    mv "$out/$name.csv.tmp" "$out/$name.csv"
  done
done
echo 'material,max_dtm,roots,all,all_fen,all_bitboard,all_square,some,some_fen,some_bitboard,some_square,dtm,dtm_fen,dtm_bitboard,dtm_square'
cat "$out"/*v*.csv
