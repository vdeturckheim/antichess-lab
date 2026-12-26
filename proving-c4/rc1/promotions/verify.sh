#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -O3 -std=c++23 verify.cpp -o "$tmp/check"
"$tmp/check" |tee "$tmp/data"
diff -u replay.csv "$tmp/data"
