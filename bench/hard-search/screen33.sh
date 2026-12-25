#!/usr/bin/env bash
# Search unmeasured ranges for wins with at most 33 expanded tree nodes.
# Run after short.sh. Reuse its 25 exact minima.
set -euo pipefail
d=build/hard-33
s=bench/hard-search
b=build/hard-short
mkdir -p "$d"
export d b
{
  awk -F, 'NR>1 {print $1"\t"$4}' "$s/refute.csv"
  awk -F, 'NR>1 && !seen[substr($1,1,12)]++ {split($3,m," "); print substr($1,1,12),$2,m[1],m[2]}' "$s/refute.csv" |
  while read -r key row first second;do
    printf '%s\t%s\n' "$key" "$(build/paths fen "$(sed -n "${row}p" tests/harder.fen)" "$first" "$second")"
  done
} |LC_ALL=C sort |awk -F '\t' 'NR==FNR{known[$1]++;next} !known[$1]' "$b/input.tsv" - >"$d/input.tsv"
run_screen(){
  set -euo pipefail
  local key fen name n calls
  IFS=$'\t' read -r key fen < <(sed -n "${1}p" "$d/input.tsv")
  name=$d/$key
  [[ -s $name.csv ]] && return 0
  "$b/tree" 33 <<<"$fen" >"$name.moves"
  n=$(awk -F, '$2>0&&(!m||$2<m){m=$2}END{print m+0}' "$name.moves")
  calls=$(awk -F, '{s+=$3}END{printf "%.0f",s}' "$name.moves")
  if ((n)); then
    "$b/check" "$n" <<<"$fen" >"$name.json" 2>"$name.stats"
    test "$(build/replay "$fen" "$name.json")" = "win,$n"
    awk -v key="$key" -v n="$n" -v calls="$calls" '{for(i=1;i<=4;i++)sub(/^[^=]*=/,"",$i); if($2!=n)exit 1;print key","n","$3","$4","calls}' "$name.stats" >"$name.part"
  else
    echo "$key,0,,,$calls" >"$name.part"
  fi
  mv "$name.part" "$name.csv"
}
export -f run_screen
seq "$(wc -l <"$d/input.tsv"|tr -d ' ')" | xargs -P "${THREADS:-3}" -n1 bash -ec 'run_screen "$1"' _
echo 'key,minimum_or_zero,relaxed_strategies,array_calls,bitboard_calls' >"$d/results.csv"
while read -r key rest;do cat "$d/$key.csv";done <"$d/input.tsv" >>"$d/results.csv"
awk -F, 'NR>1{n++;if($2>0)w++}END{print w,n}' "$d/results.csv"
