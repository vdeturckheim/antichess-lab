#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '7p;8p;17p' "$d/counter.tsv"| "$d/nc6/expand"| "$d/nc6/expand" >"$d/after.tsv"
cat "$d/after.tsv"|cut -c73-|head -10
wc -l "$d/after.tsv"
COMPACT=$d/freeze TARGET_COLOR=black MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=105 DISCOUNT=1 bash bench/frontier/deep.sh after 78000000 8 6 1 "$d/after.tsv"
