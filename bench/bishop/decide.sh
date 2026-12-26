#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk 'NR==1||NR==8||NR==11||NR==12||NR==85||NR==99' "$d/b27/list"|cut -d' ' -f2-; }
case "$1" in
35) choose|MOVE_ORDER=9 "$wave" b35 145000000 22 6 0 white;;
36) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b36 131000000 22 8 2 white;;
37) awk 'NR==85||NR==99' "$d/b27/list"|cut -d' ' -f2-|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b37 23100000 20 8 2 white;;
esac
