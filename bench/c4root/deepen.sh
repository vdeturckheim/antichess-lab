#!/usr/bin/env bash
set -euo pipefail
d=build/c4root
from=$1
to=$2
test -s "$d/$from/focus"
mkdir -p "$d/$to"
c++ -std=c++23 -O3 -mcpu=native -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE bench/hard-search/discount.cpp -o "$d/freeze"
COMPACT=$d/freeze TARGET_COLOR=white MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=105 DISCOUNT=1 \
  bash bench/frontier/deep.sh "c4$to" "${SLOTS:-95000000}" "${WORKERS:-12}" 6 1 "$d/$from/focus"
cp "$d/$from/overrides" "$d/$to/overrides"
awk -v run="build/frontier/c4$to/" '{print $1"\t"run NR}' "$d/$from/order" >>"$d/$to/overrides"
bash bench/c4root/lift.sh "$to"
