#!/usr/bin/env bash
set -euo pipefail
export OMP_NUM_THREADS=2
(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) > 52000000 ))
rm -rf job
mkdir -p job/trees
PROOFS=job/trees SCORES=job/scores ../search.cuda 3000000 0 bands256 <batch >job/csv
../lift.base job/trees job/out batch <batch 2>job/check
test "$(wc -l <job/scores)" = "$(wc -l <batch)"
