#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
tag=$1
from=$2
to=$3
out=$tag-f$from
for i in $(seq "$from" "$to");do cat "$d/$tag/$i.next";done |awk -F'\t' '!seen[$2]++' >"$d/$out.tsv"
export COMPACT=$d/freeze TARGET_COLOR=white MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=92 DISCOUNT=1
bash bench/frontier/deep.sh "$out" "${BUDGET:-140000000}" "${WORKERS:-8}" 6 1 "$d/$out.tsv"
