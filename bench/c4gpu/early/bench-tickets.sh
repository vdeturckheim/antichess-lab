#!/usr/bin/env bash
# From a GB10 worker directory. Arguments are input, mode, budget, roots, order.
set -euo pipefail
export OMP_NUM_THREADS=2 LC_ALL=C
input=$1 mode=$2 budget=$3 roots=$4 order=$5
[[ $order == ABBA || $order == BAAB ]]
(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) > 52000000 ))
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
head -n "$roots" "$input" >"$tmp/tasks"
test "$(wc -l <"$tmp/tasks")" -eq "$roots"
for i in 0 1 2 3;do
  letter=${order:i:1}
  bin=./ticket-$letter
  d=$tmp/$i
  mkdir -p "$d/trees"
  start=$(date +%s%3N)
  PROOFS=$d/trees SCORES=$d/scores "$bin" "$budget" 0 "$mode" <"$tmp/tasks" >"$d/csv"
  ./lift.base "$d/trees" "$d/out" "$tmp/tasks" <"$tmp/tasks" 2>"$d/check" || { cat "$d/check" >&2; exit 1; }
  echo "$letter $(($(date +%s%3N)-start)) $(tail -1 "$d/csv" | cut -d, -f5-7)"
  awk '{print $1,$5}' "$d/scores" >"$d/results"
  test "$(wc -l <"$d/results")" -eq "$roots"
  if (( i ));then
    paste "$tmp/0/results" "$d/results" | awk '
      $1!=$3 || ($2 && $4 && $2!=$4){exit 1}
      $2!=$4 {n++}END{if(n)print "coverage differences",n}'
    if ! cmp -s "$tmp/0/trees/certificates.tsv" "$d/trees/certificates.tsv";then echo "journal differs";fi
  fi
done
