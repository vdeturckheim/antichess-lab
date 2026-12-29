#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cd "$scratch"
"${CXX:-g++}" -std=c++20 -O3 -I"$repo" "$here/graft.cpp" -o graft

# Two fully legal move orders leading to the same forced capture and terminal
# child. The common continuation includes a promotion to a knight.
tail_moves=f3e5c6e5e2e3d7d5c3d5d8d5a2a4d5d2c1d2e5d3c2d3f6d7e3e4c7c6d2f4b7b5a4b5c6b5a1a7a8a7f4g5a7b7g5e7e8e7d1b3e7e8b3f7e8f7e4e5d7e5d3d4h7h5d4e5c8d7f1b5b7b5g2g3b5b2g3g4h5g4e5e6b2f2e6d7h8h2h1h2f2h2d7d8nf8b4d8f7b4e1f7g5e1d2g5h7
first="xg1f3g8f6b1c3b8c6$tail_moves"
second="xb1c3b8c6g1f3g8f6$tail_moves"
child="${second}h2h7"
won='{"outcome":"win","children":[]}'
lost='{"outcome":"loss","children":[{"move":"h2h7","proof":{"outcome":"win","children":[]}}]}'
board='8/6pN/8/8/6p1/8/3b3r/8 b - - 3 29'
initial='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
printf '%s\t%s\n' "$first" "$lost" >book
printf '%s\t%s\n' "$first" "$board" "$second" "$board" "$second" "$board" \
  "$child" '8/6pr/8/8/6p1/8/3b4/8 w - - 0 30' x "$initial" >targets
printf '%s\t%s\n' "$first" "$lost" "$second" "$lost" "$child" "$won" >expected
./graft book targets | cmp - expected
./graft - targets <book | cmp - expected
./graft book - <targets | cmp - expected
./graft /dev/null targets >out
test ! -s out

# Invalid sources must fail before any output, even after a valid record.
cp book bad
printf '%s\t%s\n' "$second" "$won" >>bad
if ./graft bad targets >out;then exit 1;fi
test ! -s out
printf '%s\t%s\n' "$first" "${lost}garbage" >bad
if ./graft bad targets >out;then exit 1;fi
test ! -s out
# Wrong clock, repeated ancestors and ignored mandatory capture.
for pair in "$second|${board%3 29}4 29" \
            "xg1f3g8f6f3g1f6g8|${initial%0 1}4 3" \
            "xc2c4b7b5a2a3|$board";do
    printf '%s\t%s\n' "${pair%|*}" "${pair#*|}" >bad
    if ./graft book bad >out;then exit 1;fi
    test ! -s out
done
echo PASS
