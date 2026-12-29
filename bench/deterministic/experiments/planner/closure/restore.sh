#!/usr/bin/env bash
# Merge frozen levels into one search. The newest level carries the
# cumulative book. Do not read a level that is still being written.
set -euo pipefail
umask 077
export LC_ALL=C
b=$(realpath "$1")
src=$(realpath "$2")
chain=$(realpath "$3")
mkdir -- "$4"
cd "$4"
touch MIGRATING followup hints.tsv
levels=("$src")
for ((i=1; ;i++));do
    d=$chain/layer.$i
    [[ -e $d/PREPARED && -s $d/positions.tsv ]] || break
    levels+=("$d")
done
last=${levels[-1]}
cp "$last/positions.tsv" positions.tsv
cp "$last/base.tsv" base.tsv
for d in "${levels[@]}";do
    if [[ -f "$d/inputs.sha256" ]];then (cd "$d";sha256sum --quiet -c inputs.sha256);fi
    cat "$d/roots" >>all
    cat "$d/tried.txt" >>tried
    for ((i=1; ;i++));do
        step=$d/step.$i
        [[ -e $step/COMPLETE ]] || break
        (cd "$step";sha256sum --quiet -c records.sha256)
        cat "$step/tasks.txt" >>tried
        if [[ $d == "$last" ]];then cat "$step/fresh" >>base.tsv;fi
    done
done
sort -u all >roots
sort -u tried >tried.txt
"$b/frontier" roots base.tsv >plan
wc -l roots tried.txt base.tsv positions.tsv plan
touch PREPARED
