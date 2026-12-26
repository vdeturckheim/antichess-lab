#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
ambiguity(){ awk 'NR==17||NR==18||NR==21||NR==25' "$d/sw1/list"|cut -d' ' -f2-;echo "$bishop d7d5 c3d5 d8d5 d1c2"; }
case "$1" in
 5) ambiguity | "$wave" sw5 370000000 23 6 0 black;;
 6) ambiguity |while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=20 "$wave" sw6 85000000 21 8 2 black;;
 7) ambiguity |while read -r p;do kids "$p";done|while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=19 "$wave" sw7 18800000 19 8 2 black;;
esac
