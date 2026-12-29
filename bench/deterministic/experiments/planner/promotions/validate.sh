#!/usr/bin/env bash
# Confirm the selected settings without tuning further. Each arm gets
# the same input order. The GPU runs between the two CPU widths.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$5"
base=$(realpath "$5")
echo 'worker,round,slots,arm,threads,verified,black,white,expanded,wall_us'
for trial in {1..4};do
    if ((trial%2));then order=(cpu6 cuda cpu12);else order=(cpu12 cuda cpu6);fi
    for x in "${order[@]}";do
        case "$x" in
            cpu*)export ORDER=cpu WORKERS=${x#cpu} CAPS=49152;;
            cuda)export ORDER=gpu CAPS=262144;;
        esac
        dir=$base/$trial.$x
        bash "$p/sweep.sh" "$1" "$2" "$3" "$4" bands128 "$dir" >"$dir.csv"
        tail -1 "$dir.csv" |awk -v id="${ID:-A}" -v t="$trial" -F, \
            'BEGIN{OFS=","}{print id,t,$3,$5,$6,$7,$8,$9,$10,$11}'
        cmp "$p/signs.tsv" "$dir"/*/signs
    done
done
