#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk 'NR==368||NR==402||NR==406' "$d/b22/list"|cut -d' ' -f2-; }
case "$1" in
27) choose|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b27 21300000 20 8 2 white;;
28) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b28 225000000 22 8 2 white;;
29) choose|MOVE_ORDER=9 "$wave" b29 178000000 22 6 0 white;;
esac
