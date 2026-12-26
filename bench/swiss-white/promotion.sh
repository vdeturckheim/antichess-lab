#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
extract(){ awk -F, '$5=="unknown"&&$4!~/c7b8/{print $4}' "$d/sw15/data"; }
case "$1" in
18) extract| MOVE_ORDER=0 DEPTH=20 "$wave" sw18 128000000 22 8 2 white;;
19) extract|while read -r p;do kids "$p";done | MOVE_ORDER=0 DEPTH=19 "$wave" sw19 16500000 19 8 2 white;;
esac
