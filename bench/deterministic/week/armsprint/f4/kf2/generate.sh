#!/usr/bin/env bash
# Regenerate the White win against 15...Nxh3 using local table hints.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
: "${WDL:?set WDL to local antichess tables}"
key=$(cut -f1 "$d/bxe6.sign")
export PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=50 PILOT_PATH_LIMIT=511 PILOT_DEFER_MISSING=1
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX PILOT_GRAFT PILOT_REPLAN
if [[ ${FRESH:-0} == 1 ]];then
    "$p/pilot" "$key" 4 53400000 13 4 >plan 2>plan.log
else
    zstd -dc "$d/bxe6.seed.zst" >plan
fi
"${FINISH:-$p/finish-small}" "$key" plan 123000000 step >stats 2>finish.log
printf '%s\t1\n' "$key" >manifest
"$v/verify" step <manifest >claim
"$v/verifybits" step <manifest|cmp - claim
awk -v k="$key" '$1!=k||NF!=6||$2!=-1{exit 1}END{if(NR!=1)exit 1}' claim
cat claim
