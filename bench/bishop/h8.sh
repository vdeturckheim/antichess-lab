#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk '(NR>=134&&NR<=139)||NR==142' "$d/b7/list"|cut -d' ' -f2-; }
case "$1" in
17) choose|ply|ply|while read -r p;do echo "$(build/bishop/paths fen "$start" $p)"$'\t'"$p";done|awk -F'\t' '!seen[$1]++{print $2}'|MOVE_ORDER=0 DEPTH=18 "$wave" b17 18100000 19 8 2 white;;
18) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b18 180000000 22 8 2 white;;
esac
