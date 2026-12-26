#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
position=$'\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
for move in c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2;do
 position=$("$d/expand" <<<"$position" |awk -v m="$move" 'substr($1,length($1)-3)==m')
 test -n "$position"
done
echo "$position" >"$d/qc.tsv"
"$d/expand" <"$d/qc.tsv" >"$d/qc1.tsv"
"$d/expand" <"$d/qc1.tsv" >"$d/qc2.tsv"
export COMPACT=$d/four-wide
BLACK_DEPTH=110 TARGET_COLOR=black bash bench/frontier/deep.sh qc2 115000000 12 4 1 "$d/qc2.tsv"
