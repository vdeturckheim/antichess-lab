#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
case "$1" in
3) printf '%s\n' "$queen a2a7 a8a7" "$queen h7g7 f2e1" "$queen h7h8 f2e1" "$queen h7h8 f2g1" "$queen e1f2 h8h7" |ply|ply|MOVE_ORDER=0 DEPTH=20 "$wave" b3 41500000 21 8 2 white;;
4) awk 'NR==1||NR==2||NR==3||NR==8||NR==9||NR==14||NR==16||NR==23||NR==24||NR==49||NR==50||NR==51||NR==52' "$d/b3/list"|cut -d" " -f2-|ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b4 23700000 20 8 2 white;;
esac
