#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
sed -n '1p;2p;3p;258p;263p;388p;447p' "$d/force4.tsv" >"$d/pick.tsv"
export COMPACT=$d/four-wide
TARGET_COLOR=black bash bench/frontier/deep.sh pick 75000000 4 16 3 "$d/pick.tsv"
