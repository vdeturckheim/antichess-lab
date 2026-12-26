#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
kids "$queen" | while read -r p;do kids "$p";done | MOVE_ORDER=0 DEPTH=20 "$wave" sw2 33000000 20 8 2 white
kids "$queen" | MOVE_ORDER=0 DEPTH=19 "$wave" sw3 40000000 20 8 2 black
