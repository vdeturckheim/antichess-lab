#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk 'NR==2||NR==51||NR==52' "$d/b30/list"|cut -d' ' -f2-; }
case "$1" in
32) choose|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b32 21800000 20 8 2 white;;
33) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b33 167000000 22 8 2 white;;
34) choose|MOVE_ORDER=9 "$wave" b34 143000000 22 6 0 white;;
esac
