#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
for f in minimum check;do
  c++ -O3 -std=c++23 "$f.cpp" -o "$d/$f"
done
"$d/minimum" >"$d/results.csv"
cmp "$d/results.csv" results.csv
"$d/check" <results.csv
