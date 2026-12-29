#!/usr/bin/env bash
# pool.cpp invokes this script sequentially in an isolated trial directory.
set -euo pipefail
export OMP_NUM_THREADS=2
(( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>36000000 ))
d=$(mktemp -d work.XXXXXXXX)
mkdir "$d/trees"
PROOFS=$PWD/$d/trees SCORES=$PWD/$d/scores ./gpu "${QUEUE_BUDGET:-1000000}" 0 material128 <batch >"$d/csv"
test "$(wc -l <"$d/scores")" = "$(wc -l <batch)"
../lift.base "$d/trees" "$d/out" batch <batch 2>"$d/log"
ln -s "$d" next
mv -Tf next job
