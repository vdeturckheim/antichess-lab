#!/usr/bin/env bash
set -euo pipefail
dir=build/pressure-study
mkdir -p "$dir"
head -6 tests/ladder.fen >"$dir/ladder.fen"
{
  head -1 "$dir/ladder.fen"
  for trial in 1 2 3; do cat "$dir/ladder.fen"; done
} >"$dir/width.in"
echo 'mode,width,trial,position,expanded,stored,verified,search_us,total_us,hits,batches,levels,tasks' >"$dir/width.csv"
for w in 4096 128 512 2048 1024; do
  for backend in negamax material bands; do
    echo "$backend $w"
    ANTI_PROFILE=1 taskset -c 7 build/antichess "$backend" prove 20000000 "$w" \
      <"$dir/width.in" >/dev/null 2>"$dir/width.log"
    awk -v mode="$backend" -v width="$w" '
      BEGIN{OFS=","}
      NF!=9{exit 1}
      NR>1{for(i=1;i<=9;i++)sub(/^[^=]+=/,"",$i);print mode,width,1+int((NR-2)/6),1+(NR-2)%6,$0}
      END{if(NR!=19)exit 1}' "$dir/width.log" >>"$dir/width.csv"
  done
done
