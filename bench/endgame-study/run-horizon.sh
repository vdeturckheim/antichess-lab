#!/usr/bin/env bash
# Extend first-capture horizons beyond 100 where other two-rook/knight
# diagnostics do not already give an independent forward solve.
set -euo pipefail
export LC_ALL=C
out=${HORIZON_DIR:-build/clock-horizon}
mkdir -p "$out"
c++ -O3 -std=c++20 bench/endgame-study/horizon.cpp -o "$out/horizon"
echo 'material,deadline,white_still_late,black_still_late,fen'
for dir in "$@"; do
  for row in "$dir"/results/*.csv; do
    name=${row##*/}
    name=${name%.csv}
    if [[ $name == NKKvRK || $name == RKKvNK ]]; then continue; fi
    if ! awk -F, '$4=="0"&&$6>$7{hit=1}END{exit !hit}' "$row"; then continue; fi
    rank="$dir/ranks/$name.i16"
    digest=$(cat "$dir/results/$name.sha256")
    printf '%s  %s\n' "$digest" "$rank" | sha256sum --check --status
    "$out/horizon" "$name" "$rank" >"$out/$name.csv.tmp"
    mv "$out/$name.csv.tmp" "$out/$name.csv"
    cat "$out/$name.csv"
  done
done
