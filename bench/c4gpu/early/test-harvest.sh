#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -std=c++20 -O3 -I. bench/c4gpu/early/harvest.cpp -o "$tmp/harvest"
cd "$tmp"
printf 'x\t8/8/8/8/8/2p5/1P6/8 w - - 0 1\n' >all
printf 'xa2a3\t8/8/8/8/8/2p5/1P6/8 w - - 98 22\n' >todo
printf 'xa2a4\t8/8/8/8/8/2p5/1P6/8 w - - 99 22\n' >>todo
printf 'xb2c3\t8/8/8/8/8/2P5/8/8 b - - 0 17\n' >>todo
printf 'xh2h3\t8/8/8/8/8/2p5/1P6/8 b - - 0 17\n' >>todo
cat todo >>all
child='{"outcome":"win","children":[]}'
proof='{"outcome":"loss","children":[{"move":"b2c3","proof":'"$child"'}]}'
printf 'x\t%s\n' "$proof" >journal
printf 'xa2a3\t%s\nxb2c3\t%s\n' "$proof" "$child" >expected
./harvest all todo journal | LC_ALL=C sort >actual
cmp expected actual
# Reject the entire input if any later source fails, even after collecting hits.
printf 'x\t%s\n' "$child" >>journal
if ./harvest all todo journal >bad;then exit 1;fi
test ! -s bad
