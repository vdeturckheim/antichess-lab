#!/usr/bin/env bash
set -euo pipefail
m=bench/minimum
d=build/minimum
mkdir -p "$d"
c++ -std=c++20 -O3 "$m/check.cpp" -o "$d/check"
c++ -std=c++20 -O3 "$m/tree.cpp" -o "$d/tree"
for s in openings children ext;do
 src=bench/frontier/results/$s
 awk -F '\t' 'NR==FNR {f[$1]=$2;next} {split($0,a,",");if(a[2]=="win" && a[4]+0<=33)print a[4]"\t"a[1]"\t"f[a[1]]}' "$src/input.tsv" "$src/results.csv"
done | LC_ALL=C sort -n >"$d/small.tsv"
export d
run_case(){
  local row="$1" key budget fen base min
  IFS=$'\t' read -r budget key fen < <(sed -n "${row}p" "$d/small.tsv")
  base="$d/$key"
  [[ -s $base.csv ]] && return 0
  "$d/tree" "$budget" <<<"$fen" >"$base.moves"
  min=$(awk -F, '$2>0&&(!m||$2<m){m=$2}END{print m}' "$base.moves")
  test -n "$min"
  "$d/check" "$min" <<<"$fen" >"$base.json" 2>"$base.stats"
  test "$(build/replay "$fen" "$base.json")" = "win,$min"
  awk -v key="$key" -v budget="$budget" -v min="$min" '{for(i=1;i<=4;i++)sub(/^[^=]*=/,"",$i);if($2!=min)exit 1;print key","budget","min","$3","$4}' "$base.stats" >"$base.csv"
}
export -f run_case
seq "$(wc -l <"$d/small.tsv")" |xargs -P "${THREADS:-3}" -n1 bash -ec 'run_case "$1"' _
{
 echo key,original,minimum,strategies,calls
 cut -f2 "$d/small.tsv" | LC_ALL=C sort | while read -r key;do
   cat "$d/$key.csv"
 done
} >"$d/results.tmp"
