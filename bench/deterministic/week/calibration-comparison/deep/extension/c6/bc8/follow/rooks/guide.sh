#!/usr/bin/env bash
# Optional, compare a fresh completion from a preselected plan with the archive.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: guide.sh PILOT_SOURCE PILOT_BIN NAME NEW_DIR' >&2;exit 2; }
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
: "${WDL:?provide colon-separated absolute local antichess table directories}"
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$1")
bin=$(realpath "$2")
name=$3
case "$name" in rook|later|parent|cut4) ;; *) exit 2 ;; esac
key=$(sed -n '2p' "$here/../rh4/rooks")$(awk -v n="$name" '$1==n{print $2}' "$here/dags")
read -r cut slots steps < <(awk -v n="$name" '$1==n{print $2,$3,$4}' "$here/pilot.tsv")
mkdir "$4";cd "$4"
zstd -dc "$here/$name.plan.zst" >plan
if [[ ${FRESH:-0} == 1 ]];then
    "$bin/pilot" "$key" "$cut" "$slots" 14 4 >new.plan 2>new.log
    cmp new.plan plan
fi
bash "$src/complete.sh" "$bin" "$key" plan "$steps" run 0
cmp run/verified/verify.sign "$here/$name.tsv"
zstd -dc "$here/$name.dag.zst" |cmp - run/verified/1.dag
