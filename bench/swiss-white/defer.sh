#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
awk 'NR==84||NR==111||NR==165' "$d/sw8/list" | cut -d' ' -f2- | while read -r p;do kids "$p b2a3";done | MOVE_ORDER=0 DEPTH=18 "$wave" sw13 36500000 20 8 2 white
