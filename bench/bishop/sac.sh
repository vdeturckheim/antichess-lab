#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk 'NR==1||NR==51||NR==216||NR==229||NR==230||NR==232||NR==233' "$d/b7/list"|cut -d' ' -f2-; }
case "$1" in
9) choose|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b9 33400000 20 8 2 white;;
10) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b10 165000000 22 8 2 white;;
esac
