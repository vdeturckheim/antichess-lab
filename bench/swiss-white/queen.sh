#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
sed -n '33,42p' "$d/sw17/list" |cut -d' ' -f2- | while read -r p;do kids "$p";done | MOVE_ORDER=0 DEPTH=18 "$d/swiss-wave" sw21 32700000 20 8 2 white
