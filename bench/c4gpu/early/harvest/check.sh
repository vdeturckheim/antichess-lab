#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -std=c++20 -O2 tests/replay.cpp -o "$tmp/replay"
while read -r id nodes fen;do
  gzip -dc "bench/c4gpu/early/harvest/$id.json.gz" >"$tmp/tree"
  test "$("$tmp/replay" "$fen" "$tmp/tree")" = "win,$nodes"
  echo "$id win $nodes"
done <<'END'
A 1061 3k1b1r/3nnppp/P7/4p3/1P6/1K5N/R3PPPP/2B2B1R w - - 0 15
B 1515 3k3r/4b1pp/P7/4pp2/8/5P2/R2KP1PP/5BNR w - - 0 17
C 707 4kbnr/P2n2pp/4pp2/8/1P6/1K6/R3PPPP/2B2BNR w - - 4 15
D 370 5kr1/5pbp/P1P1p3/8/8/8/R1K1PPPP/5BNR w - - 1 18
END
