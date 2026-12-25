#!/usr/bin/env bash
set -euo pipefail
index=$1
core=$2
slots=$3
bits=$4
scale=$5
slack=$6
shift 6
name=build/runs/$index-$slots-$bits-$scale-$slack
if [[ -n ${BLACK_DEPTH:-} ]]; then name=$name-b$BLACK_DEPTH; fi
for m in "$@"; do name="$name-$m"; done
mkdir -p build/runs
if [[ -s $name.csv ]]; then cat "$name.csv"; exit 0; fi
fen=$(sed -n "${index}p" tests/harder.fen)
taskset -c "$core" build/compact "$slots" "$bits" "$scale" "$slack" "$name.json" "$@" <<< "$fen" >"$name.tmp" 2>"$name.edges"
if [[ $# == 0 ]] && grep -Eq '^(win|loss),' "$name.tmp"; then
 build/replay "$fen" "$name.json" >"$name.replay"
 diff <(cut -d, -f1-2 "$name.tmp") "$name.replay"
fi
mv "$name.tmp" "$name.csv"
echo "$name $(cat "$name.csv")"
