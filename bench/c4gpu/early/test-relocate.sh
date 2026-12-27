#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -std=c++20 -O3 -I. bench/c4gpu/early/relocate.cpp -o "$tmp/relocate"
cd "$tmp"
# b2xc3 forces d4xc3, leaving White with no pieces. Moving the h7 pawn
# to b4 would introduce a second Black capture that the proof doesn't cover.
printf 'x\t8/7p/8/8/3p4/2p5/1P6/8 w - - 0 1\n' >all
printf 'xa2a3\t8/8/7p/8/3p4/2p5/1P6/8 w - - 0 1\n' >todo
printf 'xa2a4\t8/8/8/8/1p1p4/2p5/1P6/8 w - - 0 1\n' >>todo
printf 'xb2b3\t8/8/7p/8/3p4/2p5/1P6/8 w - - 99 51\n' >>todo
cat todo >>all
tree='{"outcome":"win","children":[{"move":"b2c3","proof":{"outcome":"loss","children":[{"move":"d4c3","proof":{"outcome":"win","children":[]}}]}}]}'
printf 'x\t%s\n' "$tree" >journal
printf 'xa2a3\t%s\n' "$tree" >expected
./relocate all todo journal >actual
cmp expected actual
