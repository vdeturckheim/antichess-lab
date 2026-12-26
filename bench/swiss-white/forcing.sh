#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
case "$1" in
25) awk 'NR==12||NR==21||NR==23||NR==24||NR==33' "$d/sw24/list"|cut -d' ' -f2-|MOVE_ORDER=0 DEPTH=20 "$d/white-wave" sw25 237000000 22 8 2 white;;
26) awk 'NR==12||NR==21||NR==23||NR==24||NR==33' "$d/sw24/list"|cut -d' ' -f2-|MOVE_ORDER=9 "$d/white-wave" sw26 191000000 22 6 0 white;;
27) awk 'NR==12||NR==21||NR==23||NR==24||NR==33' "$d/sw24/list"|cut -d' ' -f2-|while read -r p;do kids "$p";done|while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=18 "$d/white-wave" sw27 25400000 20 8 2 white;;
esac
