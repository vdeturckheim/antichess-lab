#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
c++ -std=c++20 -O2 "$here/../check.cpp" -o check
c++ -std=c++20 -O2 "$here/combine.cpp" -o combine

# From 3.a4 Qd7. At the first root White has two winning witnesses.
# The d3d4 witness is shorter, but requires both legal Black captures.
root=xc2c4b7b5c4b5d7d6a2a4d8d7b1c3d7b5c3b5d6d5b5a7a8a7e2e4d5e4f1d3e4d3d1b3a7a4b3d3a4a1d3h7a1c1h7h8c1e1h8g7f8g7d2d3g7b2g1f3e1h1f3d2h1h2f2f3h2g2f3f4g2d2
parent="$root"d3d4
win='{"outcome":"win","children":[{"move":"f4f5","proof":{"outcome":"loss","children":[{"move":"c8f5","proof":{"outcome":"win","children":[]}}]}}]}'
other='{"outcome":"loss","children":[{"move":"d2d3","proof":{"outcome":"win","children":[{"move":"f5f6","proof":{"outcome":"loss","children":[{"move":"b2f6","proof":{"outcome":"win","children":[]}},{"move":"e7f6","proof":{"outcome":"win","children":[]}},{"move":"g8f6","proof":{"outcome":"win","children":[]}}]}}]}},{"move":"c8f5","proof":{"outcome":"win","children":[{"move":"d3d4","proof":{"outcome":"loss","children":[{"move":"b2d4","proof":{"outcome":"win","children":[]}},{"move":"d2d4","proof":{"outcome":"win","children":[]}}]}}]}}]}'
printf '%s\n' x "$root" "$parent" >parents
printf '%s\t%s\n' "$parent"b2d4 "$win" >children
./combine parents children >partial
test ! -s partial
printf '%s\t%s\n' "$root"f4f5 "$other" >>children
./combine parents children | ./check >single
printf '%s\t1\t11\n' "$root" | cmp - single
printf '%s\t%s\n' "$parent"d2d4 "$win" >>children
./combine parents children >complete
./check <complete >report
printf '%s\t1\t8\n%s\t-1\t7\n' "$root" "$parent" | cmp - report
# Shuffled or repeated inputs cannot alter output or fill a missing reply.
tac parents >reverse
{ tac children;cat children; } >repeat
./combine reverse repeat |cmp - complete
# A terminal parent is a proof by itself.
echo "$parent"b2d4f4f5c8f5 >leaf
./combine leaf /dev/null | ./check |grep -q $'\t1\t1$'
reject(){
    if ./combine "$@" >output 2>error;then exit 1;fi
    [[ ! -s output && -s error ]]
}
printf 'xg1f3g8f6f3g1f6g8\n' >cycle
reject cycle children
printf 'xc2c4b7b5e2e4\n' >ignored_capture
reject ignored_capture children
{ cat children; printf '%s\t%s!\n' "$parent"b2d4 "$win"; } >trailing
reject parents trailing
printf '%s\t%s\n' "$parent" "$win" >wrong_key
reject parents wrong_key
echo PASS
