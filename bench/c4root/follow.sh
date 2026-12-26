#!/usr/bin/env bash
set -euo pipefail
d=build/c4root
r=bench/c4root
f=build/frontier
case "${1:-}" in
  steer)
    awk -F'\t' '$1~/^c2c4(b8a6c4c5|g8f6e2e4|a7a5b2b4)/{print $1"\t"$2}' "$d/map" >"$d/book"
    { sed -n '2p' "$d/book"
      "$d/expand" <"$d/book"|grep -E '^c2c4(a7a5........d1c2|g8f6........f1d3)'|"$d/expand"
    } >"$d/steer"
    TAG=c4steer WORKERS=5 DEPTH=23 SLOTS=18600000 ROUNDS=5 SCALE=7 SLACK=2 bash "$f/adaptive.sh" "$d/steer";;
  pair)
    grep -E '^c2c4(d7d5c4d5d8d5g2g4c8g4|b8c6b2b4c6b4d1c2b4a2)[[:space:]]' "$d/six" >"$d/pair"
    test "$(wc -l <"$d/pair")" = 2
    COMPACT=$d/shared TARGET_COLOR=white MOVE_ORDER=9 CLOSED_BITS=24 BLACK_DEPTH=110 DISCOUNT=1 REPACK=1 bash "$f/deep.sh" c4pair 950000000 2 6 1 "$d/pair"
    TAG=c4pairgrow WORKERS=10 DEPTH=24 SLOTS=16000000 ROUNDS=4 SCALE=7 SLACK=1 bash "$f/adaptive.sh" "$d/pair"
    awk -F'\t' '$3=="-"&&($1~/^c2c4b8c6.*h1h2....$/||$1~/^c2c4b8c6.*a2a7....$/||$1~/^c2c4d7d5.*d1a4....$/){print $1"\t"$2}' "$f/c4pairgrow/pool" >"$d/sharp"
    COMPACT=$d/shared TARGET_COLOR=white MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=94 DISCOUNT=1 REPACK=1 bash "$f/deep.sh" c4sharp 110000000 8 6 1 "$d/sharp"
    TAG=c4pairgrow WORKERS=12 DEPTH=23 SLOTS=11000000 ROUNDS=21 RESUME=5 SCALE=6 SLACK=1 bash "$f/adaptive.sh" "$d/pair";;
  rook)
    bash "$r/rook.sh"
    export COMPACT=$d/shared TARGET_COLOR=white CLOSED_BITS=22 DISCOUNT=1 REPACK=1
    MOVE_ORDER=2 BLACK_DEPTH=24 RESET_LAYER=1 bash "$f/deep.sh" c4b6 190000000 6 2 2 "$d/b6"
    sed -n '1p;4p;6p;8p;10p;12p;14p' "$d/b6" >"$d/hold"
    MOVE_ORDER=1 BLACK_DEPTH=55 bash "$f/deep.sh" c4hold 185000000 6 7 1 "$d/hold";;
  *) exit 1;;
esac
