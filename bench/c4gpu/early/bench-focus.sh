#!/usr/bin/env bash
# Run from a GB10 worker with search and lift.base, passing wave, mode, budget, order.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=2
wave=$1 mode=$2 budget=$3 order=$4
small=$((205000000/budget))
wide=$((4*small))
[[ $order == AB || $order == BA ]]
(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) > 65000000 ))
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
head -n "$wide" "waves/$wave/deep" >"$tmp/tasks"
test "$(wc -l <"$tmp/tasks")" -eq "$wide"
for name in "${order:0:1}" "${order:1:1}";do
  d=$tmp/$name
  export PROOFS=$d/trees
  mkdir -p "$PROOFS"
  width=$small
  if [[ $name == B ]];then width=$wide;fi
  split -l "$width" "$tmp/tasks" "$d/job"
  start=$(date +%s%3N)
  for input in "$d"/job??;do
    SCORES="$input.score" ./search "$budget" 0 "$mode" <"$input" >"$input.csv"
  done
  stop=$(date +%s%3N)
  ./lift.base "$PROOFS" "$d/checked" "$tmp/tasks" <"$tmp/tasks"
  echo "$wave $name $width search_ms=$((stop-start)) verified_ms=$(($(date +%s%3N)-start))"
  awk '{print $1,$5}' "$d"/job??.score >"$d/outcomes"
  test "$(wc -l <"$d/outcomes")" -eq "$wide"
done
paste "$tmp/A/outcomes" "$tmp/B/outcomes" | awk '
  NF!=4 || $1!=$3 || ($2 && $4 && $2!=$4){bad++}
  $2!=$4{print "different coverage",NR,$2,$4}
  END{exit (bad!=0)}'
cmp "$tmp/A/outcomes" "$tmp/B/outcomes"
cmp "$tmp/A/trees/certificates.tsv" "$tmp/B/trees/certificates.tsv"
echo identical
