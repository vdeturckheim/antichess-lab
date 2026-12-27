#!/usr/bin/env bash
# Two one-capture losses. One target is already registered. The other
# needs to be discovered from an unresolved parent and registered first.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir -p fixture/trees
printf 'x\t8/8/8/8/8/2p5/1P6/8 w - - 0 1\n' >fixture/seed
printf 'xg\t8/8/8/8/8/7p/6P1/8 w - - 0 1\n' >>fixture/seed
cp fixture/seed fixture/all.tsv
printf 'xb2c3\t8/8/8/8/8/2P5/8/8 b - - 0 1\n' >>fixture/all.tsv
printf 'xa\t8/8/8/8/8/2P5/8/8 b - - 1 2\n' >>fixture/all.tsv
printf 'xq\t8/8/8/8/8/7P/8/8 b - - 1 2\n' >>fixture/all.tsv
printf '%s\t{"outcome":"win","children":[]}\n' xa xq >fixture/trees/certificates.tsv
MISSING_LIMIT=3 bash "$p/closure.sh" fixture result
grep -Fx 'after,5,1,3,1,1,1,1,1' result/summary.csv
grep -Fx 'after,6,0,1,1,0,1,1,1' result/missing/summary.csv
test "$(wc -l <fixture/all.tsv)" = 5
test "$(wc -l <fixture/trees/certificates.tsv)" = 2
echo 'Registered and missing-child recovery fixtures passed.'
