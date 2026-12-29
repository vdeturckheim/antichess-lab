#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
c++ -std=c++20 -O2 "$d/check.cpp" -o check

reject(){
    if ./check "$@" >actual 2>error;then
        echo "unexpected success" >&2
        exit 1
    fi
    [[ ! -s actual && -s error ]]
}

promo=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6c8b7c6b7d8d7b7a8
ep=xc2c4b7b5c4b5d7d6a2a3a7a5
printf '%s\n' x xc2c4 "$promo"k "$ep"b5a6 | ./check --positions >actual
{
    printf 'x\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1\n'
    printf 'xc2c4\trnbqkbnr/pppppppp/8/8/2P5/8/PP1PPPPP/RNBQKBNR b - c3 0 1\n'
    printf '%s\tK3kbnr/p1pqpppp/3p4/8/P7/8/1P1PPPPP/RNBQKBNR b - - 0 6\n' "$promo"k
    printf '%s\trnbqkbnr/2p1pppp/P2p4/8/8/P7/1P1PPPPP/RNBQKBNR b - - 0 4\n' "$ep"b5a6
} | cmp - actual
for suffix in n b r q k;do echo "$promo$suffix";done | ./check --positions >/dev/null
for bad in '' c2c4 xc2c xc2c4k "$promo" "$promo"p "$ep"g1f3 xc2c4b7b5e2e4;do
    reject --positions <<<"$bad"
done

# The last two positions from the verified 3.a4 Qd7 strategy.
penultimate=xc2c4b7b5c4b5d7d6a2a4d8d7b1c3d7b5c3b5d6d5b5a7a8a7e2e4d5e4f1d3e4d3d1b3a7a4b3d3a4a1d3h7a1c1h7h8c1e1h8g7f8g7d2d3g7b2g1f3e1h1f3d2h1h2f2f3h2g2f3f4g2d2d3d4b2d4f4f5
last="$penultimate"c8f5
win='{"outcome":"win","children":[]}'
loss='{"outcome":"loss","children":[{"move":"c8f5","proof":{"outcome":"win","children":[]}}]}'
printf '%s\t%s\n' "$last" "$win" "$penultimate" "$loss" >valid
./check <valid >actual
printf '%s\t1\t1\n%s\t-1\t2\n' "$last" "$penultimate" | cmp - actual
reject --positions <<<"$last"d2d1
reject --positions <valid
reject </dev/null
cat valid valid | reject
grep -q 'duplicate key' error
printf '%s\t%s\n' "$penultimate" "$win" | reject
printf '%s\t%s\n' "$last" "$loss" | reject
printf '%s\t%s \n' "$last" "$win" | reject
printf '%s\t%s\n' x "$win" | reject
reject <<<"$last"
reject --positions <<<xg1f3g8f6f3g1f6g8
grep -q 'prefix repetition' error

# Repeat the initial board across the prefix / certificate boundary.
printf '%s\t%s\n' xg1f3g8f6f3g1 '{"outcome":"win","children":[{"move":"f6g8","proof":{"outcome":"loss","children":[]}}]}' | reject
grep -q 'row 1 repetition' error

# Non-repeating quiet path. The final knight move raises the clock to 99.
quiet=xb1c3g8f6a1b1f6h5b1a1b8a6g1f3a6c5f3g1h5f6g1f3c5a6f3h4f6g8c3e4a8b8e4c3g8h6a1b1h6g8h4f3a6c5f3d4b8a8h1g1a8b8b1a1c5a6d4b3g8h6b3d4b8a8a1b1a6b8d4b3h6f5c3a4f5h6g1h1b8c6a4c3c6b8b3a1h6f5c3a4f5d6a1b3d6b5b1a1b8c6h1g1c6e5g1h1a8b8h1g1h8g8a1b1g8h8g1h1h8g8b3a1b8a8a1b3g8h8h1g1b5d6g1h1a8b8b1a1b8a8b3d4h8g8a4c3a8b8d4b3e5g6c3a4b8a8a1b1g6e5h1g1a8b8g1h1e5g6h1g1d6b5g1h1g8h8b3a1b5d6a1b3d6f5h1g1g6e5g1h1b8a8a4c3f5h4
./check --positions <<<"$quiet" | grep -q ' 98 50$'
reject --positions <<<"$quiet"b3c5
grep -q 'draw risk' error
echo PASS
