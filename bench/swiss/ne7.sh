#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
position=$'\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
for move in c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7;do
 position=$("$d/nc6/expand" <<<"$position" |awk -v m="$move" 'substr($1,length($1)-3)==m')
 test -n "$position"
done
echo "$position" >bench/swiss/ne7.tsv
WORKERS=13 TAG=ne7 ROUNDS=14 SLOTS=14500000 DEPTH=23 SCALE=6 SLACK=1 bash bench/frontier/adaptive.sh bench/swiss/ne7.tsv
