#!/usr/bin/env bash
set -euo pipefail
dir=build/pressure-study
mkdir -p "$dir"
fen=$(head -1 tests/harder.fen)
for mode in pressure/1 dfpn/1 bands/4096 negamax/4096 material/4096; do
  name="nc3-${mode%/*}"
  echo "$mode"
  echo "$fen" | ANTI_PROFILE=1 taskset -c 5-9,15-19 build/antichess "${mode%/*}" prove 1000000000 "${mode#*/}" >"$dir/$name.json" 2>"$dir/$name.log"
  cat "$dir/$name.log"
  if ! grep -q 'verified=0 ' "$dir/$name.log"; then
    build/replay "$fen" "$dir/$name.json"
    sha256sum "$dir/$name.json"
  fi
done
