#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
bash ../verify.sh >/dev/null
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -O3 -std=c++23 check.cpp -o "$tmp/check"
for file in *.dag.xz; do
  xz -dc "$file" | "$tmp/check" "${file%.dag.xz}" >>"$tmp/results"
done
diff -u replay.csv "$tmp/results"
