#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ sed -n '9p' "$d/b17/list"; sed -n '1p;6p' "$d/b20/list";sed -n '16p' "$d/b22/list";sed -n '280p' "$d/b4/list"; }
case "$1" in
24) choose|cut -d' ' -f2-|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b24 21500000 20 8 2 white;;
25) choose|cut -d' ' -f2-|MOVE_ORDER=9 "$wave" b25 180000000 22 6 0 white;;
26) choose|cut -d' ' -f2-|MOVE_ORDER=2 DEPTH=21 "$wave" b26 155000000 22 7 1 white;;
esac
