#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk 'NR==7||NR==17||NR==22||NR==23||NR==101' "$d/b12/list"|cut -d' ' -f2-; }
case "$1" in
14) choose|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b14 24800000 20 8 2 white;;
15) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b15 152000000 22 8 2 white;;
16) choose|MOVE_ORDER=9 "$wave" b16 116000000 22 6 0 white;;
esac
