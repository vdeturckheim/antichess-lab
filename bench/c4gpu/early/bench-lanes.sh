#!/usr/bin/env bash
# Run from an idle GB10 worker, passing a saved input list and a mode without suffix.
set -euo pipefail
export OMP_NUM_THREADS=2 LC_ALL=C
input=$1 mode=$2 budget=$3 roots=$4
shift 4
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
head -n "$roots" "$input" >"$tmp/tasks"
test "$(wc -l <"$tmp/tasks")" -eq "$roots"
test "$(cut -f1 "$tmp/tasks"|sort -u|wc -l)" -eq "$roots"
(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) > 52000000 ))
touch "$tmp/all"
for width in "$@";do
  d=$(mktemp -d "$tmp/run.XXXXXX")
  mkdir "$d/trees"
  t=$(date +%s%3N)
  PROOFS=$d/trees SCORES=$d/scores ./search "$budget" 0 "$mode$width" <"$tmp/tasks" >"$d/csv"
  ./lift.base "$d/trees" "$d/out" "$tmp/tasks" <"$tmp/tasks" 2>"$d/check" || { cat "$d/check" >&2;exit 1; }
  elapsed=$(($(date +%s%3N)-t))
  test "$(wc -l <"$d/scores")" -eq "$roots"
  awk -F '\t' '$2!=0{print $1,$2}' "$d/out/status.tsv" >>"$tmp/all"
  awk -F '\t' -v mode="$mode" -v w="$width" -v ms="$elapsed" -v n="$roots" -v b="$budget" '
    {solved+=($2!=0);loss+=($2==-1);nodes+=$5}
    END{print mode,w,b,n,ms,solved,loss,nodes}' "$d/out/status.tsv"
done
awk '($1 in a)&&a[$1]!=$2{exit 1}{a[$1]=$2}' "$tmp/all"
