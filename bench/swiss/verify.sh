#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
r=bench/swiss
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
c++ -O3 -std=c++23 bench/frontier/expand.cpp -o "$d/expand"
c++ -O3 -std=c++23 tests/replay.cpp -o "$d/check"
tar -zxf bench/qc/trees.tar.gz -C "$d" qc3
position=$'\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
for move in c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2;do
  position=$("$d/expand" <<<"$position" |awk -v m="$move" 'substr($1,length($1)-3)==m')
  test -n "$position"
done
"$d/expand" <<<"$position" >"$d/list"
test "$(wc -l <"$d/list")" = 28
while IFS=$'\t' read -r k fen; do
  move=${k: -4}
  case $move in
    f8c5) grep -Fxq "$k"$'\t'"$fen" "$r/bc5.tsv";continue;;
    b8c6) grep -Fxq "$k"$'\t'"$fen" "$r/nc6.tsv";file=$r/nc6.json;;
    *) id=$(awk -F, -v k="$k" '$1=="qc3"&&$3==k&&$4=="win"{print $2}' bench/qc/trials.csv)
      file="$d/qc3/$id.json";;
  esac
  printf '%s,' "$move"
  "$d/check" "$fen" "$file"
done <"$d/list" >"$d/results"
awk -F, '$2!="win"{exit 1}{n+=$3}END{if(NR!=27)exit 1;print NR,"verified White wins,",n,"nodes"}' "$d/results"
cat "$d/results"
