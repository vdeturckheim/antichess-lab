#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
stem(){ sed -n '1p' "$d/b27/list"|cut -d' ' -f2-; }
case "$1" in
38) stem|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b38 27800000 20 8 2 white;;
39) stem|MOVE_ORDER=9 "$wave" b39 223000000 22 6 0 white;;
esac
