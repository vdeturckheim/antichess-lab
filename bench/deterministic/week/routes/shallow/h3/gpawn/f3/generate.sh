#!/usr/bin/env bash
# Optional search experiment. Use replay.sh to validate published evidence offline.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
p=$(realpath "$2")
mkdir -- "$3"
cd "$3"
: "${WDL:?set WDL to local antichess table directories}"
key=$(cut -f1 "$d/kf2.sign")
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=50 PILOT_PATH_LIMIT=511 PILOT_DEFER_MISSING=1
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX PILOT_GRAFT PILOT_REPLAN
if [[ ${FRESH:-0} == 1 ]];then
    "$p/pilot" "$key" 4 111500000 14 0 >plan 2>plan.log
else
    zstd -dc "$d/kf2.seed.zst" >plan
fi
"${FINISH:-$p/finish-small}" "$key" plan 123000000 step >stats 2>finish.log
printf '%s\t1\n' "$key" >manifest
"$w/verify-dag" step <manifest >claim
"$w/verify-dag-bits" step <manifest|cmp - claim
awk -v k="$key" '$1!=k||NF!=6||$2!=1{exit 1}END{if(NR!=1)exit 1}' claim
cat claim
