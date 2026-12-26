#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
core(){ awk 'NR==27||NR==28||NR==31||NR==33||NR==60||NR==67' "$d/b5/list"|cut -d' ' -f2-; }
case "$1" in
7) core|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b7 33700000 20 8 2 white;;
8) core |MOVE_ORDER=9 "$wave" b8 162000000 22 6 0 white;;
esac
