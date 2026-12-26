#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
for p in 'd7d5 c3d5 d8d5' 'd7d5 c3d5 e6d5' 'b8a6 b5a6 c8a6' 'c8a6 b5a6 b8a6';do kids "$bishop $p";done |MOVE_ORDER=0 DEPTH=18 "$wave" sw4 30500000 20 8 2 black
