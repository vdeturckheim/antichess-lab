#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
case "$1" in
23) awk 'NR==76||NR==77||NR==82||NR==34||NR==31||NR==35||NR==37' "$d/sw21/list"|cut -d' ' -f2- |MOVE_ORDER=0 DEPTH=20 "$d/white-wave" sw23 173000000 22 8 2 white;;
24) awk 'NR==76||NR==77||NR==82' "$d/sw21/list"|cut -d' ' -f2- |while read -r p;do kids "$p";done|while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=18 "$d/white-wave" sw24 25900000 20 8 2 white;;
esac
