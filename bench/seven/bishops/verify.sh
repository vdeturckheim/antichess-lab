#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-}" in
  "") n=7 ;;
  --full) n=10 ;;
  *) echo "usage: bash verify.sh [--full]" >&2; exit 1 ;;
esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for tool in count reverse examples; do
  "${CXX:-c++}" -O3 -std=c++20 "$tool.cpp" -o "$work/$tool"
done
# The first six columns of each CUDA file have the same units as totals.csv.
awk -F, 'NR==1 || $1 ~ /^B+vB$/' ../results/results.csv ../large/results.csv \
  | cut -d, -f1-6 >"$work/gpu"
head -n 15 totals.csv >"$work/seven"
cmp "$work/gpu" "$work/seven"
head -n "$((2*n+1))" totals.csv >"$work/expected"
for tool in count reverse; do
  "$work/$tool" "$n" >"$work/result"
  cmp "$work/expected" "$work/result"
  echo "$tool agrees through $n against one"
  if [[ $n == 10 ]]; then
    "$work/$tool" --boundary >"$work/active"
    cmp boundary.csv "$work/active"
    echo "$tool checked the synthetic limit"
  fi
done
"$work/examples" < examples.tsv
