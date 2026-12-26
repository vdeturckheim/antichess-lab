#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
"$d/bc5/expand" <"$d/bc5/10.next" |"$d/bc5/expand" >"$d/late.tsv"
COMPACT=$d/freeze TARGET_COLOR=white MOVE_ORDER=2 CLOSED_BITS=21 BLACK_DEPTH=100 DISCOUNT=1 bash bench/frontier/deep.sh late 128000000 9 7 2 "$d/late.tsv"
