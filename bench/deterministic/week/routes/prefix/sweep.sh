#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 6 ]] || { echo 'usage: sweep.sh TOOLS VARIANT SAMPLE SLOTS NEW_DIR PARITY' >&2;exit 2; }
w=$(realpath "$1")
variant=$(realpath "$2")
sample=$(realpath "$3")
cap=$4
parity=$6
[[ $parity == 0 || $parity == 1 || $parity == all ]]
mkdir "$5"
cd "$5"
for cmd in "$w/jobs/split" "$variant"; do [[ -x $cmd ]]; done
while read -r id clock immediate key; do
    [[ $parity == all || $((id%2)) == "$parity" ]] || continue
    if [[ -n ${RAM_FLOOR_KIB:-} ]];then
        awk -v n="$RAM_FLOOR_KIB" '/^MemAvailable:/ {if($2<n)exit 1}' /proc/meminfo
    fi
    mkdir "$id"
    order="control guarded"
    if ((id%4<2)); then order="guarded control"; fi
    for mode in $order; do
        exe=$w/jobs/split
        if [[ $mode == guarded ]]; then exe=$variant;fi
        stem=$id/$mode
        "$exe" "$key" black "$cap" 13 5 6 "$stem.open" >"$stem.tsv" 2>"$stem.log"
        IFS=, read -r actual expanded used trees gaps duration <"$stem.log"
        [[ $actual == "$key" ]]
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "$mode" "$expanded" "$used" "$trees" "$gaps" "$duration" >>raw.tsv
    done
done <"$sample"
