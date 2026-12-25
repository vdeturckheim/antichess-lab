#!/usr/bin/env bash
set -euo pipefail
f=bench/frontier
d=build/frontier
mkdir -p "$d"
c++ -O3 -std=c++23 "$f/dag.cpp" -o "$d/dag"
export COMPACT="$d/dag"
while read -r suite name slots workers scale slack depth color reset;do
 [[ $name == run ]] && continue
 [[ $# == 0 || "$name" == "$1" ]] || continue
 from="$f/results/$suite"
 awk -F'\t' -v run="$name" 'NR==FNR{row[$1]=$0;next}
   {split($0,t,",");if(t[2]==run){if(!(t[1] in row))exit 1;print row[t[1]]}}' \
   "$from/input.tsv" "$from/trials.csv" >"$d/$name.tsv"
 test -s "$d/$name.tsv"
 unset RESET_LAYER
 if [[ $reset == 1 ]];then export RESET_LAYER=1;fi
 TARGET_COLOR=$color BLACK_DEPTH=$depth bash "$f/deep.sh" \
   "redo-$name" "$slots" "${THREADS:-$workers}" "$scale" "$slack" "$d/$name.tsv"
done <"$f/settings.txt"
