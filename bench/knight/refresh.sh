#!/usr/bin/env bash
# Second frozen snapshot. No reads of in-progress cGraph trials.
set -euo pipefail
export LC_ALL=C
d=build/knight
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
cat "$d"/{k,b}Graph*/*.row |awk '$1~/\.dag$/'|sort -u >"$d/pool2.list"
"$d/pack-white" "$start" 24 "$d/pool2" <"$d/pool2.list"
