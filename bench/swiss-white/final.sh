#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
case "$1" in
31) awk 'NR==98||NR==105||NR==62||NR==63' "$d/sw30/list" |cut -d' ' -f2-| MOVE_ORDER=0 DEPTH=20 "$d/white-wave" sw31 231000000 22 8 2 white;;
32) awk 'NR==98||NR==105||NR==62||NR==63' "$d/sw30/list" |cut -d' ' -f2-| MOVE_ORDER=9 "$d/white-wave" sw32 148000000 22 6 0 white;;
33) awk 'NR==98||NR==105' "$d/sw30/list"|cut -d' ' -f2-|while read -r p;do kids "$p";done|while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=18 "$d/white-wave" sw33 17000000 19 8 2 white;;
esac
