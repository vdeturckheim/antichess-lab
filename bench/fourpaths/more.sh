#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '2p;4p;10p;12p;14p;17p' "$d/ep5.tsv" >"$d/deepep.tsv"
export COMPACT=$d/four-wide
TARGET_COLOR=white bash bench/frontier/deep.sh deepep 190000000 6 3 1 "$d/deepep.tsv"
