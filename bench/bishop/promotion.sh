#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
case "$1" in
19) sed -n '50p' "$d/b14/list"|cut -d' ' -f2-|ply|ply|ply|ply|MOVE_ORDER=0 DEPTH=19 "$wave" b19 26000000 19 8 2 white;;
20) sed -n '48p' "$d/b14/list"|cut -d' ' -f2-|ply|ply|MOVE_ORDER=0 DEPTH=20 "$wave" b20 99900000 21 8 2 white;;
esac
