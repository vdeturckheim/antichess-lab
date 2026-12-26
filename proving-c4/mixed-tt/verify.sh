#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -std=c++23 -O3 bench/hard-search/check-dag.cpp -o "$tmp/check"
fen='r1b5/8/np2p3/8/4P3/7P/1p4P1/6NR w - - 0 19'
actual=$("$tmp/check" "$fen" "$here/h3-b2.dag")
[[ $actual == 'loss,49924,21014,9809,49,11' ]]
echo "$actual"
