#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
case "${1}" in
1) pair |ply|ply|MOVE_ORDER=0 DEPTH=18 "$wave" b1 50300000 21 8 2 white;;
2) pair |ply|MOVE_ORDER=0 DEPTH=22 "$wave" b2 233000000 22 8 2 white;;
esac
