#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
extract(){ awk -F, '$4~/c2c7/ && $5=="unknown"{print $4}' "$d/sw12/data"; }
case "$1" in
16) extract | MOVE_ORDER=0 DEPTH=20 "$wave" sw16 166000000 22 8 2 white;;
17) extract |while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=19 "$wave" sw17 18300000 19 8 2 white;;
esac
