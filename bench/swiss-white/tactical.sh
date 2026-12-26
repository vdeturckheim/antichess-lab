#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
case "$1" in
14) sed -n '2,3p' "$d/sw12/list" |cut -d' ' -f2-| while read -r p;do kids "$p";done |MOVE_ORDER=0 DEPTH=19 "$wave" sw14 59300000 21 8 2 black;;
15) awk 'NR==2||NR==3||NR==4' "$d/sw8/list"|cut -d' ' -f2-|while read -r p;do kids "$p";done |while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=18 "$wave" sw15 18900000 19 8 2 white;;
esac
