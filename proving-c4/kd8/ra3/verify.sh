#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
CHECK_ONLY=1 bash bench/fairy/white.sh "$tmp"
c++ -O3 -std=c++23 -I"$tmp" -Ibench/hard-search proving-c4/kd8/ra3/verify.cpp -o "$tmp/replay"
cd proving-c4/kd8/ra3
"$tmp/replay" >"$tmp/results.csv"
diff -u results.csv "$tmp/results.csv"
cat "$tmp/results.csv"
