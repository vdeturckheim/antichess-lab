#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
case "$1" in
34) awk 'NR==1||NR==12' "$d/sw33/list" |cut -d' ' -f2-|MOVE_ORDER=0 DEPTH=20 "$d/white-wave" sw34 187000000 22 8 2 white;;
35) awk 'NR==1||NR==12' "$d/sw33/list" |cut -d' ' -f2-|while read -r p;do kids "$p";done|while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=18 "$d/white-wave" sw35 26000000 20 8 2 white;;
esac
