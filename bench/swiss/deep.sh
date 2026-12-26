#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '2p;4p;5p' "$d/ne7/1.tsv" >"$d/deepn.tsv"
export COMPACT=$d/freeze TARGET_COLOR=white CLOSED_BITS=22 BLACK_DEPTH=105
MOVE_ORDER=3 DISCOUNT=1 bash bench/frontier/deep.sh dn1 390000000 3 5 0 "$d/deepn.tsv" &
pid=$!
MOVE_ORDER=16 DISCOUNT=2 bash bench/frontier/deep.sh dn2 220000000 3 8 3 "$d/deepn.tsv"
wait "$pid"
