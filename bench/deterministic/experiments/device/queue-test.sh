#!/usr/bin/env bash
# From the Kd8 service directory. Compare identical ordered private queues.
set -euo pipefail
export OMP_NUM_THREADS=2 LC_ALL=C
umask 077
in=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
for row in ${ORDER:-0 1 1 0};do
    trial=${trial:-0}
    tmp=$out/$trial
    mkdir "$tmp"
    if [[ $row == 1 ]];then export FRONTIER_TT=1;else unset FRONTIER_TT;fi
    t0=$(date +%s%N)
    PROOFS=$tmp SCORES=$tmp/scores ./gpu "${BUDGET:-4000000}" 0 material128 <"$in" >"$tmp/log"
    t1=$(date +%s%N)
    [[ $(wc -l <"$tmp/scores") == "$(wc -l <"$in")" ]]
    awk '$5!=0{print $1"\t"$5}' "$tmp/scores"|sort >"$tmp/signs"
    shopt -s nullglob
    for f in "$tmp"/*.json;do
        printf '%s\t' "$(basename "$f" .json)"
        cat "$f"
    done >"$tmp/proofs"
    : >"$tmp/audit"
    if [[ -s $tmp/proofs ]];then
        ./pull/audit-gains "$(wc -l <"$tmp/signs")" --inspect <"$tmp/proofs" >"$tmp/audit"
    fi
    awk -F, '{print $1"\t"($2=="win"?1:-1)}' "$tmp/audit"|sort|cmp - "$tmp/signs"
    awk -F, '$4=="checked"{print $1"\t"($2=="win"?1:-1)}' "$tmp/audit" >"$tmp/strict"
    t2=$(date +%s%N)
    printf '%s,%s,%s,%s,%s,%s,%s\n' "$trial" "$row" "$(tail -1 "$tmp/log"|cut -d, -f1-8)" \
        "$(wc -l <"$tmp/audit")" "$(((t1-t0)/1000))" "$(((t2-t0)/1000))" "$(wc -l <"$tmp/strict")" |tee -a "$out/metrics"
    trial=$((trial+1))
done
