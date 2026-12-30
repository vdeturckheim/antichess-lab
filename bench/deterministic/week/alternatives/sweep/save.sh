#!/usr/bin/env bash
# Only inputs, exact histories, replayable trees and measurements.
set -euo pipefail
[[ $# == 2 ]]
d=$(realpath "$1")
test -s "$d/gpu/COMPLETE"
mkdir "$2";cd "$2"
cp "$d/gpu/"{rounds.tsv,COMPLETE} "$d/report" .
for f in gaps variants gpu/trace.tsv gpu/proofs.tsv;do
    zstd -q -6 -c "$d/$f" >"${f##*/}.zst"
done
