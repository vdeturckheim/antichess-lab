#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
out=${1:?supply a fresh output directory}
mkdir "$out"
for seed in 89 201;do
  COMPARE_WDL=1 SEARCH_SEED=$seed bash bench/learn-cost/live.sh "$out/$seed"
  bash bench/learn-cost/bundle.sh "$out/$seed"
done
