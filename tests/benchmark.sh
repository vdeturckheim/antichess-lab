#!/usr/bin/env bash
# One initialization round, then repeated solves with fresh trees.
set -euo pipefail
engine=${1:-build/antichess}
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-6}
rounds=${ROUNDS:-11}
positions=${POSITIONS:-tests/openings.fen}
budget=${BUDGET:-10000000}
count=$(wc -l < "$positions")
for config in ${CONFIGS:-cpu/32 gpu/256 cpu/256}; do
    mode=${config%/*}
    batch=${config#*/}
    for ((i=0;i<=rounds;i++)); do cat "$positions"; done |
        "$engine" "$mode" prove "$budget" "$batch" 2>&1 >/dev/null |
        awk -v name="$config" -v n="$count" -v rounds="$rounds" '
        /^expanded=/ {
            if ($3=="verified=0") {print "Unsolved",name,NR > "/dev/stderr"; exit 1}
            split($5,t,"=")
            if (NR>n) print name, (NR-1)%n+1, int((NR-1)/n), t[2]
            next
        }
        {print > "/dev/stderr";exit 1}
        END {if(NR!=n*(rounds+1)) exit 1}'
done
