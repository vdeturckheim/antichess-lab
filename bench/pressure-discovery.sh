#!/usr/bin/env bash
# Coverage search, three independent concurrent roots. Allow 65+ GB free.
set -euo pipefail
dir=build/pressure-study
mkdir -p "$dir"
for group in 2 5; do
  pids=()
  for offset in 0 1 2; do
    index=$((group+offset))
    fen=$(sed -n "${index}p" tests/harder.fen)
    (
      name="$dir/discovery-$index"
      taskset -c "$((5+offset))" build/antichess pressure prove 1000000000 1 <<<"$fen" >"$name.json" 2>"$name.log"
      echo "$index $(cat "$name.log")"
      if ! grep -q 'verified=0 ' "$name.log"; then
        build/replay "$fen" "$name.json"
      fi
    ) &
    pids+=("$!")
  done
  for pid in "${pids[@]}"; do wait "$pid"; done
done
