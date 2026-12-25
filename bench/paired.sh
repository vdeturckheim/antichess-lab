#!/usr/bin/env bash
# Follow-up on the full four-ply input, after choosing the minimum-cost scout.
set -eu
ulimit -c 0
export OMP_NUM_THREADS=20
engine=${ENGINE:-build/campaign/solver}
d=build/paired
mkdir -p "$d"
cp build/scale/input.tsv "$d/input.tsv"
for slots in 500000 1000000 1100000; do
  echo "$(date -u +%FT%TZ) $slots"
  "$engine" "$slots" 3 cpu cpuOffers scoutMin128 scoutSkipMin128 scoutSkipMinTight128 scoutOfferMin128 scoutOfferSkipMin128 <"$d/input.tsv" >"$d/3200-$slots.csv.part"
  mv "$d/3200-$slots.csv.part" "$d/3200-$slots.csv"
done
echo "Complete $(date -u +%FT%TZ)"
