#!/usr/bin/env bash
# Compare the optional screen to completed unscreened steps.
set -euo pipefail
export LC_ALL=C PASSES=2
unset FISH HINTS BOOK
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
source=$(realpath "$2")
mkdir -- "$3"
cd "$3"
for i in {22..25};do
    orig=$source/step.$i
    for _ in {1..160};do [[ -e $orig/COMPLETE ]] && break;sleep 2;done
    [[ -e $orig/COMPLETE ]]
    dir=step.$i
    mkdir "$dir"
    cp "$orig/tasks.txt" "$dir/"
    cp "$orig/search/attempts.csv" "$dir/baseline.csv"
    cp "$orig/search/status.tsv" "$dir/baseline.tsv"
    SCREEN_RATIO=32 bash "$p/../../solve.sh" "$b" "$dir/tasks.txt" "$dir/search" 13000000 "${WORKERS:-3}"
    awk 'NR==FNR{r[$1]=$2;next} $2!=r[$1]{print $1,r[$1],$2;
        if($2!="unknown" && r[$1]!="unknown")bad++}END{exit bad>0}' \
        "$dir/baseline.tsv" "$dir/search/status.tsv" >"$dir/diff"
    echo "$i changed $(wc -l <"$dir/diff") deferred $(wc -l <"$dir/search/deferred.txt")"
done
