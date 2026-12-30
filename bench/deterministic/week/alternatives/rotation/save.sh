#!/usr/bin/env bash
# Save raw task keys and replayable outcomes. No framework or host paths.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
data=$(realpath "$1")
mkdir "$2";cd "$2"
test -e "$data/COMPLETE"
gzip -nc "$data/all" >all.gz
cp "$data/new/"{dispatch,selection} .
mkdir past
for f in "$data"/history/round.*;do
    [[ -e $f/gpu/COMPLETE ]] || continue
    n=${f##*/round.}
    gzip -nc "$f/gpu/scores.tsv" >"past/${n%%.*}.gz"
done
for arm in old new;do
    mkdir "$arm"
    cp "$data/$arm.run/"{rounds.tsv,COMPLETE} "$arm/"
    gzip -nc "$data/$arm.keys" >"$arm/keys.gz"
    gzip -nc "$data/$arm.run/proofs.tsv" >"$arm/proofs.gz"
done
