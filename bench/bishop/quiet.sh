#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
choose(){ sed -n '73p;74p;87p' "$d/b38/list"|cut -d' ' -f2-; }
case "$1" in
40) choose|MOVE_ORDER=0 DEPTH=20 "$wave" b40 131000000 22 8 2 white;;
41) choose|MOVE_ORDER=9 "$wave" b41 104000000 21 6 0 white;;
esac
