#!/usr/bin/env bash
# Preserve complete move trees for each lane and the exact cut after
# the first quarter of CPU fallback. No server metadata is exported.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 && -e $1/COMPLETE ]]
mkdir "$2"
d=$(realpath "$2")
cd "$1"
cp times.tsv keys "$d/"
for lane in cpu gpu hybrid;do
    cp "$lane/result.zst" "$d/$lane.zst"
    if [[ $lane != cpu ]];then
        cp "$lane/gpu/rounds.tsv" "$d/$lane.rounds"
        cp "$lane/gpu/scores.tsv" "$d/$lane.scores"
    fi
    if [[ $lane != gpu ]];then
        cp "$lane/search.csv" "$d/$lane.csv"
    fi
done
cp hybrid/{quarter.tsv,top} "$d/"
cp hybrid/gpu/signs.tsv "$d/first.tsv"
