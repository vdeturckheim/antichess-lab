#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
ends(){ awk 'NR==1||NR==2||NR==109||NR==118' "$d/sw27/list" |cut -d' ' -f2-; }
case "$1" in
 28) ends |MOVE_ORDER=0 DEPTH=20 "$d/white-wave" sw28 240000000 22 8 2 white;;
 29) ends |MOVE_ORDER=9 "$d/white-wave" sw29 190000000 22 6 0 white;;
 30) ends |while read -r p;do kids "$p";done|while read -r p;do kids "$p";done |MOVE_ORDER=0 DEPTH=18 "$d/white-wave" sw30 23300000 20 8 2 white;;
esac
