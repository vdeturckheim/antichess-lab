#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
keys(){ awk 'NR==9||NR==24' "$d/sw35/list" |cut -d' ' -f2-; }
case "$1" in
36) keys |MOVE_ORDER=0 DEPTH=20 "$d/white-wave" sw36 151000000 22 8 2 white;;
37) keys |MOVE_ORDER=9 "$d/white-wave" sw37 110000000 22 6 0 white;;
38) keys |while read -r p;do kids "$p";done|while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=18 "$d/white-wave" sw38 15800000 19 8 2 white;;
esac
