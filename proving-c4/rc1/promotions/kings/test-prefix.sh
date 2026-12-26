#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -std=c++23 -O3 reduce.cpp -o "$tmp/reduce"
"${CXX:-c++}" -std=c++23 -O3 ../../../../bench/hard-search/check-dag.cpp -o "$tmp/check"
fen=$(head -1 ../../g4/lines.tsv | cut -f2)
cp ../../g4/1.dag "$tmp/2.raw"
cd "$tmp"
head -c 2 2.raw >1.raw
printf '1\t%s\n' "$fen" >one
if ./reduce height --group <one 2>/dev/null; then exit 1; fi
./reduce height --prefix-group <one
test ! -e 1.reduced
printf '2\t%s\n' "$fen" >>one
./reduce height --prefix-group <one
./check "$fen" 1.reduced
echo a1a1 >1.raw
if ./reduce height --prefix-group <one 2>/dev/null; then exit 1; fi
