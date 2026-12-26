#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
for p in "$queen" "$bishop";do kids "$p";done | MOVE_ORDER=0 DEPTH=19 "$wave" sw1 175000000 22 8 2 white
