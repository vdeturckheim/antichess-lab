#!/usr/bin/env bash
set -euo pipefail
fen=$(sed -n 5p tests/harder.fen)
d=build/bridge-root
base=$d/full
/usr/bin/time -f '%e,%M' -o "$base.time" "$d/bridge" 3 1 5000000 "$fen" "$d/start" >"$base.dag" 2>"$base.log"
"$d/check" "$fen" "$base.dag" >"$base.replay"
{
  head -1 build/bridge-root.csv
  echo "3,$(head -1 "$base.log"|cut -d, -f3-5),$(cat "$base.time"),$(cat "$base.replay")"
} >build/bridge-full.csv
cat build/bridge-full.csv
