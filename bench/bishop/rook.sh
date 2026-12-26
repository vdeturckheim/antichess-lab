#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ awk 'NR==45||NR==61||NR==111||NR==112||NR==113||NR==118||NR==120' "$d/b17/list"|cut -d' ' -f2-; }
case "$1" in
21) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b21 154000000 22 8 2 white;;
22) choose|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b22 17100000 19 8 2 white;;
23) awk 'NR==5||NR==8||NR==9||NR==15||NR==18||NR==23||NR==24' "$d/b17/list"|cut -d' ' -f2-|MOVE_ORDER=0 DEPTH=20 "$wave" b23 155000000 22 8 2 white;;
esac
