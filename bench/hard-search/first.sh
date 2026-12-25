#!/usr/bin/env bash
# Test all first positions for short Black-winning strategies.
set -euo pipefail
cap=${1:-64}
((cap>=3 && cap<=128))
d=build/first-$cap
mkdir -p "$d"
c++ -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" bench/hard-search/relax.cpp -o "$d/relax"
root='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
build/paths moves "$root" |while read -r move;do
  printf '%s\t%s\n' "$move" "$(build/paths fen "$root" "$move")"
done >"$d/input.tsv"
test "$(wc -l <"$d/input.tsv"|tr -d ' ')" = 20
{
  echo 'key,minimum_or_zero,bitboard_calls,hits,seconds'
  while IFS=$'\t' read -r key fen;do
    build/hard-short/tree "$cap" <<<"$fen" >"$d/$key.moves"
    awk -F, -v key="$key" '$2>0&&(!m||$2<m){m=$2}{s+=$3;h+=$4}END{printf "%s,%d,%.0f,%.0f,%s\n",key,m+0,s,h,$5}' "$d/$key.moves"
  done <"$d/input.tsv"
} >"$d/first.csv" &
pid=$!
"$d/relax" "$cap" "$d" <"$d/input.tsv" >"$d/other.csv"
wait "$pid"
diff <(cut -d, -f1,2 "$d/first.csv") <(cut -d, -f1,2 "$d/other.csv")
while IFS=$'\t' read -r key fen;do
  cost=$(awk -F, -v id="$key" '$1==id{print $2}' "$d/other.csv")
  if [[ $cost != 0 ]];then
    test "$(build/replay "$fen" "$d/$key.json")" = "win,$cost"
  fi
done <"$d/input.tsv"
