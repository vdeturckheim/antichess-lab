#!/usr/bin/env bash
set -euo pipefail
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
black='8/8/8/8/8/8/p7/K7 w - - 0 1'
white='8/8/8/8/8/8/p7/K7 w - - 99 1'
# The only capture leaves Black bare. The cutoff must never masquerade
# as a genuine win for the opponent.
export BLACK_DEPTH=1
build/compact 500 8 6 0 "$d/cut.json" <<<"$black" 2>/dev/null | grep '^unknown,0,'
test ! -f "$d/cut.json"
export BLACK_DEPTH=64
build/compact 500 8 6 0 "$d/full.json" <<<"$black" 2>/dev/null | grep '^loss,2,'
build/replay "$black" "$d/full.json" | grep '^loss,2$'
build/compact 500 8 6 0 "$d/clock.json" <<<"$white" 2>/dev/null | grep '^rejected,0,'
test ! -f "$d/clock.json"
build/compact 500 8 6 0 "$d/leaf.json" a1a2 <<<"$black" 2>/dev/null | grep '^win,1,'
echo "$d/leaf.json a1a2" | build/paths join "$black" >"$d/joined.json"
cmp "$d/full.json" "$d/joined.json"
# One-byte Move encodings would lose king promotion or en passant.
for fen in '8/8/8/3pP3/8/8/8/8 w - d6 0 1' '1r6/P7/8/8/8/8/8/8 w - - 0 1';do
  build/compact 500 8 6 0 "$d/forced.json" <<<"$fen" 2>/dev/null | grep '^loss,'
  build/replay "$fen" "$d/forced.json" | grep '^loss,'
done
grep -q 'a7b8k' "$d/forced.json"
fen=$(head -1 tests/ladder.fen)
build/compact 1 8 6 0 "$d/tiny.json" <<<"$fen" 2>/dev/null | grep '^unknown,0,'
build/compact 50000 16 6 0 "$d/e4.json" <<<"$fen" 2>/dev/null | grep '^win,'
build/replay "$fen" "$d/e4.json" | grep '^win,'
