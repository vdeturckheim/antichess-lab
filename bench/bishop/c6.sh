#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
pick(){ sed -n '4p' "$d/b17/list"|cut -d' ' -f2-; }
case "$1" in
44) pick|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b44 20100000 19 8 2 white;;
45) pick|MOVE_ORDER=0 DEPTH=20 "$wave" b45 178000000 22 8 2 white;;
46) pick|MOVE_ORDER=9 "$wave" b46 119000000 21 6 0 white;;
esac
