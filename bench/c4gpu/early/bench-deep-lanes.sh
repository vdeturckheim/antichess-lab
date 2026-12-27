#!/usr/bin/env bash
# From a GB10 worker with search and lift.base, supply wave, output dir and two widths.
set -euo pipefail
export OMP_NUM_THREADS=2 LC_ALL=C
w=$1 out=$2
shift 2
case $((w%4)) in
 0) mode=negamax;budget=10000000;chunk=80;;
 1) mode=bands;budget=4000000;chunk=204;;
 2) mode=counter;budget=7000000;chunk=116;;
 3) mode=material;budget=15000000;chunk=52;;
esac
mkdir "$out"
cp "waves/$w/deep" "$out/tasks"
test "$(wc -l <"$out/tasks")" -eq 330
split -l "$chunk" "$out/tasks" "$out/job"
for width in "$@";do
  d=$out/$width
  mkdir -p "$d/trees"
  t=$(date +%s%3N)
  for j in "$out"/job??;do
    (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) >= 52000000 ))
    PROOFS=$d/trees SCORES="$d/${j##*/}.score" ./search "$budget" 0 "$mode$width" <"$j" >"$d/${j##*/}.csv"
  done
  ./lift.base "$d/trees" "$d/out" "$out/tasks" <"$out/tasks" 2>"$d/check"
  elapsed=$(($(date +%s%3N)-t))
  awk -F '\t' -v mode="$mode" -v w="$width" -v ms="$elapsed" -v wave="$w" '
    {solved+=($2!=0);loss+=($2==-1);nodes+=$5}
    END{if(NR!=330)exit 1;print wave,mode,w,ms,solved,loss,nodes}' "$d/out/status.tsv"
done
awk -F '\t' '$2{if($1 in sign && sign[$1]!=$2)exit 1;sign[$1]=$2}' "$out"/*/out/status.tsv
