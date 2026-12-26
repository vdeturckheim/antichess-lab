#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
"$d/ne7/expand" <"$d/ne7/3.next" >"$d/nking.tsv"
export COMPACT=$d/freeze TARGET_COLOR=black MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=100 DISCOUNT=1
bash bench/frontier/deep.sh nking 62000000 14 6 1 "$d/nking.tsv"
