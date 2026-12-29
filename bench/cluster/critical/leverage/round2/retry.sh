#!/usr/bin/env bash
# Reproduce a single archived C++ CPU search on Linux in a fresh directory.
set -euo pipefail
[[ $# == 5 ]] || { echo "usage: retry.sh compact audit phase key destination" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
solver=$(realpath "$1")
audit=$(realpath "$2")
mkdir "$5"
cd "$5"
gzip -dc "$d/trials.tsv.gz" | awk -F'\t' -v phase="$3" -v key="$4" '$1==phase && $2==key' >row
test "$(wc -l <row)" = 1
IFS=$'\t' read -r phase key fen cap bits weight slack depth repack prior <row
if ((repack));then export REPACK=$repack;else unset REPACK;fi
ulimit -v 4700000
printf '%s\n' "$fen" | TARGET_COLOR=white BLACK_DEPTH="$depth" nice -n 12 "$solver" "$cap" "$bits" "$weight" "$slack" proof.json >score.csv 2>moves
cat score.csv
if [[ -s proof.json ]];then
    { printf '%s\t' "$key";cat proof.json; } |nice -n 12 "$audit"
fi
