#!/usr/bin/env bash
# Run in an idle GB10 adaptive worker. Input is a saved wave's tasks file.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp "$1" "$tmp/tasks"
test "$(wc -l <"$tmp/tasks")" -eq 2400
test "$(cut -f1 "$tmp/tasks" | sort -u | wc -l)" -eq 2400
for width in 190 570;do
  d=$tmp/$width
  export PROOFS=$d/trees
  mkdir -p "$PROOFS"
  split -l "$width" "$tmp/tasks" "$d/job"
  start=$(date +%s%3N)
  for input in "$d"/job??;do
    SCORES="$input.score" ./search 1000000 0 material128 <"$input" >"$input.csv"
  done
  echo "$width $(($(date +%s%3N)-start)) ms"
  awk '{print $1,$5}' "$d"/job??.score >"$d/outcomes"
  test "$(wc -l <"$d/outcomes")" -eq 2400
done
# Replay each output even if the files differ.
same=0
diff -qr "$tmp/190/trees" "$tmp/570/trees" || same=1
for width in 190 570;do
  d=$tmp/$width
  ./lift.base "$d/trees" "$d/checked" "$tmp/tasks" <"$tmp/tasks"
done
cmp "$tmp/190/outcomes" "$tmp/570/outcomes"
exit "$same"
