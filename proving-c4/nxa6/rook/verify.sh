#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -std=c++23 -O3 verify.cpp -o "$tmp/verify"
"$tmp/verify" | tee "$tmp/results.csv"
diff -u results.csv "$tmp/results.csv"
