#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk 'NR==54||NR==55||NR==58||NR==59||NR==60||NR==79||NR==84||NR==86' "$d/b9/list"|cut -d' ' -f2-; }
case "$1" in
12) choose|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b12 23400000 20 8 2 white;;
13) choose |MOVE_ORDER=0 DEPTH=20 "$wave" b13 204000000 22 8 2 white;;
esac
