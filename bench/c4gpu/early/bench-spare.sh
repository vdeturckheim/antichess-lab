#!/usr/bin/env bash
# In a worker directory with search and lift.base, pass frozen tasks and budget/mode pairs.
set -euo pipefail
export OMP_NUM_THREADS=2 LC_ALL=C
d=$1
shift
n=$(wc -l <"$d/tasks")
test "$n" -gt 0
test "$(cut -f1 "$d/tasks"|sort -u|wc -l)" -eq "$n"
for arg in "$@";do
  mode=${arg#*/} budget=${arg%/*}
  (( n*budget <= 820000000 ))
  (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) >= 60000000 ))
  r=$d/$budget-$mode
  mkdir "$r" "$r/trees"
  t=$(date +%s%3N)
  SCORES=$r/scores PROOFS=$r/trees ./search "$budget" 0 "$mode" <"$d/tasks" >"$r/result.csv"
  ./lift.base "$r/trees" "$r/out" "$d/tasks" <"$d/tasks" 2>"$r/check"
  ms=$(($(date +%s%3N)-t))
  awk -F '\t' -v m="$mode" -v n="$n" -v b="$budget" -v t="$ms" '
    {v+=($2!=0);l+=($2==-1);c+=$5}
    END{if(NR!=n)exit 1;print m,b,n,t,v,l,c}' "$r/out/status.tsv"
done
awk -F '\t' '$2{if($1 in a&&a[$1]!=$2)exit 1;a[$1]=$2}' "$d"/*/out/status.tsv
