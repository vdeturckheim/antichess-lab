#!/usr/bin/env bash
# Optional. Rerun one recorded search on a freshly compiled prefix-aware solver.
set -euo pipefail
[[ $# == 3 && $3 =~ ^[1-9][0-9]*$ ]] || {
    echo 'usage: bash research.sh WEEK_BIN NEW_DIR DATA_ROW_NUMBER' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "${WEEK_SRC:-$d/../..}")
w=$(realpath "$1")
read -r label side cap profile scale depth key ignored < <(
    awk -v row="$3" 'NR==row+1{print}' "$d/timing.tsv"
)
mkdir -- "$2"
cd "$2"
bash "$week/routes/merge/nf3/next/build.sh" "$w" tools
WDL_PIECES=0 tools/split "$key" "$side" "$cap" "$profile" "$scale" "$depth" gaps >trees 2>measurements
cat measurements
if [[ -s trees ]]; then
    "$w/check" <trees >signs
    "$w/bits" <trees |cmp - signs
fi
echo "$label $(wc -l <trees) complete subtrees, $(wc -l <gaps) deferred"
