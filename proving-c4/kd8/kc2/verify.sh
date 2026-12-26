#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$tmp/check"
fen="3k1b1r/3nnppp/P3p3/8/1P6/8/R1K1PPPP/2B2BNR b - - 2 12"
result=$("$tmp/check" "$fen" "$p/kc2.dag")
test "$result" = win,4086,2688,991,24,2
echo "$result"
