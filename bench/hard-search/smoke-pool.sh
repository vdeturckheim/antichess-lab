#!/usr/bin/env bash
# A closed continuation may be reused, but the resulting proof still
# has to be checked against the original FEN outside the search process.
set -euo pipefail
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
export BLACK_DEPTH=96
fen=$(head -1 tests/ladder.fen)
child=$(build/paths fen "$fen" b7b5)
build/compact 100000 16 6 0 "$d/branch.json" <<< "$child" 2>/dev/null | grep '^loss,254,'
build/replay "$child" "$d/branch.json" | grep '^loss,254$'
printf '%s\t%s\n' "$d/branch.json" "$child" |build/import 12 "$d/pool.bin"
build/graft 20 12 6 0 "$d/cold.json" <<< "$fen" 2>/dev/null |grep '^unknown,0,'
POOL="$d/pool.bin" build/graft 20 12 6 0 "$d/hot.json" <<< "$fen" 2>"$d/stats" | grep '^win,255,'
grep -q '^#imports 1$' "$d/stats"
build/replay "$fen" "$d/hot.json" | grep '^win,255$'
# A halfmove claim on the outer path still rejects the imported win.
POOL="$d/pool.bin" build/graft 20 12 6 0 "$d/draw.json" <<< "${fen% 0 1} 99 1" 2>/dev/null | grep '^rejected,0,'
test ! -f "$d/draw.json"
