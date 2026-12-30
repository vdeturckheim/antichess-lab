#!/usr/bin/env bash
# Optional rediscovery from a proposed incomplete stream and local WDL.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
: "${WDL:?set WDL to the local antichess tables}"
mkdir "$2";cd "$2"
mkdir filled
zstd -qdc "$d/checkpoint.zst" >filled/unfinished
unset PILOT_RESUME_PREFIX PILOT_MERGE
export PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14 PILOT_SIDE=white PILOT_SIGN=1
export PILOT_RESUME_MOVES="$PWD/filled/unfinished"
"$bin/finish" "$(cat "$d/king")" "$d/seed" 8000000 second >completion.tsv 2>completion.log
zstd -qdc "$d/king.zst" |cmp - second/1.dag
cat completion.tsv
