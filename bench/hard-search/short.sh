#!/usr/bin/env bash
# Exact finite-tree minima for this screen using both prior algorithms.
set -euo pipefail
study=bench/hard-search
d=build/hard-short
export d
mkdir -p "$d"
for name in tree check;do c++ -O3 -std=c++20 bench/minimum/$name.cpp -o "$d/$name"; done
{
  awk -F, '$5=="win"&&$6<=40 {print $1"\t"$6"\t"$4}' "$study/refute.csv"
  # The sole small White loss can be lifted to a Black win at its parent.
  echo -e "h2h3g8h6f2f4\t32\t$(build/paths fen "$(sed -n 6p tests/harder.fen)" g8h6 f2f4)"
} |LC_ALL=C sort -k2,2n -k1,1 >"$d/input.tsv"
run_one(){
  set -euo pipefail
  local key cap fen name n
  IFS=$'\t' read -r key cap fen < <(sed -n "${1}p" "$d/input.tsv")
  name=$d/$key
  [[ -s $name.csv ]] && return 0
  "$d/tree" "$cap" <<<"$fen" >"$name.moves"
  n=$(awk -F, '$2>0&&(!m||$2<m){m=$2}END{print m}' "$name.moves")
  [[ -n $n ]]
  "$d/check" "$n" <<<"$fen" >"$name.json" 2>"$name.stats"
  test "$(build/replay "$fen" "$name.json")" = "win,$n"
  local calls
  calls=$(awk -F, '{s+=$3}END{print s}' "$name.moves")
  awk -v key="$key" -v cap="$cap" -v n="$n" -v calls="$calls" '{for(i=1;i<=4;i++)sub(/^[^=]*=/,"",$i); if($2!=n)exit 1;print key","cap","n","$3","$4","calls}' "$name.stats" >"$name.tmp"
  mv "$name.tmp" "$name.csv"
}
export -f run_one
seq "$(wc -l <"$d/input.tsv"|tr -d ' ')" | xargs -P "${THREADS:-3}" -n1 bash -ec 'run_one "$1"' _
echo 'key,initial,minimum,relaxed_strategies,array_calls,bitboard_calls' >"$d/results.csv"
while read -r key rest;do cat "$d/$key.csv";done <"$d/input.tsv" >>"$d/results.csv"
cat "$d/results.csv"
