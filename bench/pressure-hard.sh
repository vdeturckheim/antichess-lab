#!/usr/bin/env bash
set -euo pipefail
dir=build/pressure-study
mkdir -p "$dir"
for width in 8 1; do
  taskset -c 5-9,15-19 build/antichess pressure prove 200000000 "$width" \
    <tests/harder.fen >"$dir/hard$width.jsonl" 2>"$dir/hard$width.log"
done
for width in 8 1; do
  head -1 tests/harder.fen | taskset -c 5-9,15-19 build/antichess pressure prove 1000000000 "$width" \
    >"$dir/billion$width.jsonl" 2>"$dir/billion$width.log"
done
