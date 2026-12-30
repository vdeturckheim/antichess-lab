#!/usr/bin/env bash
# Optional reconstruction of the six new knight offers. 32.a4 is archived.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: discover.sh WEEK_SOURCE PILOT_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?Provide colon-separated absolute table directories}"
export LC_ALL=C PILOT_PRUNE=6 WDL_PIECES=6 PILOT_SIDE=black
export PILOT_MERGE=first PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES
dir=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
pilot=$(realpath "$2")
mkdir "$3";cd "$3"
p=$(sed -n '2p' "$dir/../../../../../rh4/rooks")h8g8h4h2g3h2c1g1h2g1b
for s in b2a1 b2a3 b3a4 b4a5 b4b5 d2e1;do
    k=${p}c3${s:0:2}f7f5$s
    if [[ ${RECORDED:-0} == 1 ]];then
        zstd -dc "$dir/plans.zst"|awk -v k="$k" 'index($1,k)==1' >"$s.plan"
    else
        PILOT_SIGN=-1 "$pilot/pilot" "${k}h7g5" 4 53000000 13 4 >"$s.plan" 2>"$s.log"
    fi
    [[ -s $s.plan ]]
    PILOT_SIGN=1 bash "$week/recovery/strike/ten-g3/pilot/complete.sh" "$pilot" "$k" "$PWD/$s.plan" \
        42000000 "$PWD/$s.done" 0 >>results.tsv
    ln -s "$s.done/verified/1.dag" "$s.dag"
done
awk '$2!=1||NF!=6{exit 1}END{if(NR!=6)exit 1}' results.tsv
cat results.tsv
