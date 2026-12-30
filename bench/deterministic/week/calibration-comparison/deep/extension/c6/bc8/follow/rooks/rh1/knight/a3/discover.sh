#!/usr/bin/env bash
# Optional native search. Reproduction of the proof needs only verify.sh.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: discover.sh WEEK_SOURCE PILOT_BIN DESCEND_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?Provide colon-separated absolute table directories}"
export LC_ALL=C WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIDE=black PILOT_SIGN=1
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1 PILOT_MERGE=first
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
pilot=$(realpath "$2")
descend=$(realpath "$3")
mkdir "$4";cd "$4"
parent=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2a2a3f7f5c1g1h2g1bc3b4g1c5b4c5
suffix=c8c7c5b4
key=$parent$suffix
if [[ ${RECORDED:-0} == 1 ]];then
    zstd -dc "$here/plan.zst" |awk -v k="$key" 'index($1,k)==1' >plan
else
    PILOT_DESCEND=$suffix "$descend" "$parent" 4 145000000 13 4 >plan 2>search.log
fi
awk -v k="$key" 'index($1,k)!=1{exit 1}END{if(!NR)exit 1}' plan
bash "$week/recovery/strike/ten-g3/pilot/complete.sh" "$pilot" "$key" "$PWD/plan" 40000000 "$PWD/out" 0 >verified
awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verified
cat verified
