#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '4p;5p;7p;8p;9p;11p;25p;26p' "$d/bc5/3.tsv" >"$d/ra7.tsv"
COMPACT=$d/freeze TARGET_COLOR=white MOVE_ORDER=9 CLOSED_BITS=22 BLACK_DEPTH=120 DISCOUNT=1 bash bench/frontier/deep.sh ra7 210000000 8 5 1 "$d/ra7.tsv"
