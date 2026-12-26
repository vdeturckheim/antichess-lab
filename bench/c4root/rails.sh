#!/usr/bin/env bash
set -euo pipefail
d=build/c4root
out=$d/rails
mkdir -p "$out"
# Include each distinct remaining position after 2.a4 exactly once.
awk -F'\t' '$1~/^c2c4....a2a4/&&$3=="-"{need[$4]=1}
  END{for(i in need)print i}' "$d/plus/rows" |sort -n >"$out/order"
awk 'FILENAME==ARGV[1]{idx[$1]=1;next}FNR in idx' "$out/order" "$d/four" >"$out/input"
wc -l "$out/input"
COMPACT=$d/shared TARGET_COLOR=white MOVE_ORDER=4 CLOSED_BITS=22 BLACK_DEPTH=85 DISCOUNT=1 REPACK=1 \
 bash bench/frontier/deep.sh c4rails 158000000 "${WORKERS:-4}" 7 2 "$out/input"
cp "$d/plus/overrides" "$out/overrides"
awk '{print $1"\tbuild/frontier/c4rails/"NR}' "$out/order" >>"$out/overrides"
bash bench/c4root/lift.sh rails
