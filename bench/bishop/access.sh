#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk 'NR==75||NR==78||NR==79||NR==190||NR==248||NR==345||NR==346' "$d/b22/list"|cut -d' ' -f2-; }
case "$1" in
42) choose|MOVE_ORDER=0 DEPTH=21 "$wave" b42 121000000 22 8 2 white;;
43) choose|MOVE_ORDER=9 "$wave" b43 138000000 22 6 0 white;;
esac
