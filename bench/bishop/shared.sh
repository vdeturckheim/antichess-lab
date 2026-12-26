#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
core(){ awk 'NR==51||NR==58||NR==88||NR==89||NR==90||NR==91' "$d/b4/list"|cut -d' ' -f2-; }
case "$1" in
5) core|ply|ply|MOVE_ORDER=0 DEPTH=20 "$wave" b5 58000000 21 8 2 white;;
6) core |MOVE_ORDER=0 DEPTH=22 "$wave" b6 258000000 22 8 2 white;;
esac
