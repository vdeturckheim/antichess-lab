#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
"$d/nc6/expand" <bench/swiss/king.tsv >"$d/counter.tsv"
"$d/nc6/expand" <bench/swiss/bc5.tsv >"$d/early.tsv"
export COMPACT=$d/freeze TARGET_COLOR=black MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=105 DISCOUNT=1
bash bench/frontier/deep.sh counter 125000000 10 6 1 "$d/counter.tsv"
bash bench/frontier/deep.sh early 410000000 3 6 1 "$d/early.tsv"
