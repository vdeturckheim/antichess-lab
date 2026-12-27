#!/usr/bin/env bash
# Fixed-budget retries on previously unresolved material256 roots.
set -euo pipefail
export OMP_NUM_THREADS=2 LC_ALL=C
d=$1
shift
test "$(wc -l <"$d/tasks")" -eq 52
test "$(cut -f1 "$d/tasks"|sort -u|wc -l)" -eq 52
for mode in "$@";do
  r=$d/$mode
  mkdir "$r" "$r/trees"
  (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) >= 52000000 ))
  t=$(date +%s%3N)
  SCORES=$r/scores PROOFS=$r/trees ./search 15000000 0 "$mode" <"$d/tasks" >"$r/result.csv"
  ./lift.base "$r/trees" "$r/out" "$d/tasks" <"$d/tasks" 2>"$r/check"
  elapsed=$(($(date +%s%3N)-t))
  awk -F '\t' -v m="$mode" -v t="$elapsed" '
    {v+=($2!=0);l+=($2==-1);c+=$5}
    END{if(NR!=52)exit 1;print m,t,v,l,c}' "$r/out/status.tsv"
done
awk -F '\t' '$2{if($1 in a&&a[$1]!=$2)exit 1;a[$1]=$2}' "$d"/*/out/status.tsv
