#!/usr/bin/env bash
# Repeat selected standalone root experiments serially. Each complete trial
# is checkpointed in build/runs. Existing records are reused.
set -euo pipefail
unset BLACK_DEPTH
run=bench/hard-search/trial.sh
"$run" 1 16 160000000 16 6 0
for index in 2 3 4 5 6 7; do
  "$run" "$index" 5 25000000 20 6 0
  "$run" "$index" 5 640000000 22 6 0
done
BLACK_DEPTH=96 "$run" 2 5 700000000 22 6 0
BLACK_DEPTH=96 "$run" 2 16 700000000 22 8 0
BLACK_DEPTH=128 "$run" 3 6 1550000000 22 6 0
BLACK_DEPTH=72 "$run" 4 7 950000000 22 6 0
BLACK_DEPTH=96 "$run" 5 8 950000000 22 6 0
BLACK_DEPTH=80 "$run" 6 9 700000000 21 6 0
BLACK_DEPTH=96 "$run" 7 15 550000000 21 6 0
BLACK_DEPTH=112 "$run" 4 7 2100000000 23 6 0
