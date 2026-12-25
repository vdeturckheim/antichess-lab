#!/usr/bin/env bash
# Raise the bitboard bound only for inputs that failed at 33.
set -euo pipefail
export cap=${1:-37}
export d=build/hard-$cap
(( cap>33 && cap<=64 ))
mkdir -p "$d"
awk -F, '$2==0 {print $1}' build/hard-33/[a-h]*.csv |LC_ALL=C sort >"$d/keys"
awk -F '\t' 'NR==FNR{include[$1]++;next} include[$1]' "$d/keys" build/hard-33/input.tsv >"$d/input.tsv"
test "$(wc -l <"$d/input.tsv"|tr -d ' ')" = 838
scan(){
  set -euo pipefail
  local key fen name
  IFS=$'\t' read -r key fen < <(sed -n "${1}p" "$d/input.tsv")
  name=$d/$key
  [[ -s $name.csv ]] && return 0
  build/hard-short/tree "$cap" <<<"$fen" >"$name.moves"
  awk -F, -v key="$key" '$2>0&&(!m||$2<m){m=$2}{s+=$3;h+=$4}END{printf "%s,%d,%.0f,%.0f,%s\n",key,m+0,s,h,$5}' "$name.moves" >"$name.part"
  mv "$name.part" "$name.csv"
}
export -f scan
seq 838|xargs -P "${THREADS:-2}" -n1 bash -ec 'scan "$1"' _
echo 'key,minimum_or_zero,bitboard_calls,hits,seconds' >"$d/results.csv"
while read -r key rest;do cat "$d/$key.csv";done <"$d/input.tsv" >>"$d/results.csv"
awk -F, 'NR>1{n++;if($2>0)w++}END{print w,n}' "$d/results.csv"
