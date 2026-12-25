#!/usr/bin/env bash
# Replay the frozen White reply sets regardless of current heuristic scores.
# Use after prefix.sh. A fresh build/runs directory is recommended.
set -euo pipefail
study=bench/hard-search
survey="$study/survey.sh"
run(){
  local phase=$1 first=$2 last=$3 slots=$4 depth=$5 n
  for ((n=first;n<=last;++n)); do
    echo "$phase wave $n"
    BLACK_DEPTH="$depth" "$survey" "$slots" 20 6 0 "$study/waves/$n.lines"
  done
}
run b4 1 3 110000000 100
BLACK_DEPTH=110 "$survey" 80000000 20 6 0 "$study/alternatives.lines"
run b4 4 8 165000000 108
run h3-c3 10 12 100000000 100
for index in 5 6 7; do
  "$study/assemble.sh" "$index" "$study"/{h4,deeper,drill,guided,next,alternatives}.lines "$study"/waves/*.lines
done
