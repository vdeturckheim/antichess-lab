#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
awk 'NR==98||NR==114||NR==121||NR==137||NR==247||NR==252||NR==224||NR==229||NR==270||NR==275||NR==201||NR==206||NR==484' "$d/ne7/4.tsv" >"$d/narrow.tsv"
COMPACT=$d/freeze TARGET_COLOR=white MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=100 bash bench/frontier/deep.sh narrow 106000000 11 6 1 "$d/narrow.tsv"
