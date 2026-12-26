#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
case "$1" in
 10) awk 'NR>=7' "$d/sw8/list"|cut -d' ' -f2-| MOVE_ORDER=0 DEPTH=18 "$wave" sw10 26500000 20 8 2 white;;
 11) head -4 "$d/sw8/list"|cut -d' ' -f2-|while read -r p;do kids "$p";done| MOVE_ORDER=0 DEPTH=19 "$wave" sw11 64000000 21 8 2 black;;
 12) awk 'NR>=142' "$d/sw7/list"|cut -d' ' -f2-|while read -r p;do kids "$p";done | MOVE_ORDER=0 DEPTH=18 "$wave" sw12 19600000 19 8 2 white;;
esac
