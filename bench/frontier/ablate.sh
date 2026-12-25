#!/usr/bin/env bash
# After match.sh, ablate the GPU while keeping the scout and routing.
set -euo pipefail
exec 9>build/five/worker.lock
flock 9
export OMP_NUM_THREADS=20
d=build/match
for suite in children branches;do
 if [[ $suite = children ]]; then b=4000000;else b=20000000;fi
 "$d/batch" "$b" 3 pressure scoutSkipMin128 scoutMin128 scoutPressureSkipMin128 \
  scoutPressureMin128 scoutPressureMinTight128 \
  <"bench/frontier/$suite.tsv" >"$d/$suite-scout.tmp"
 test "$(wc -l <"$d/$suite-scout.tmp")" -eq 25
 mv "$d/$suite-scout.tmp" "$d/$suite-scout.csv"
done
