#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ tail -2 "$d/b24/list"|cut -d' ' -f2-; }
case "$1" in
30) choose|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b30 23100000 20 8 2 white;;
31) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b31 203000000 22 8 2 white;;
esac
