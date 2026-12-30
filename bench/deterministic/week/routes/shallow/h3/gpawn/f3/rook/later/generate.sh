#!/usr/bin/env bash
# Optional proposal reconstruction and replay of a deeper conditional win.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
id=$1
w=$(realpath "$2")
v=$(realpath "$3")
p=$(realpath "$4")
mkdir -- "$5"
cd "$5"
: "${WDL:?set WDL to local table directories}"
case "$id" in
    ke3) PILOT_SIDE=black PILOT_SIGN=1
        mail=$w/verify-dag bits=$w/verify-dag-bits
        set -- 4 27700000 13 4 ;;
    kc5) PILOT_SIDE=white PILOT_SIGN=-1
        mail=$v/verify bits=$v/verifybits
        set -- 4 38700000 14 0 ;;
    *) exit 2 ;;
esac
export PILOT_SIDE PILOT_SIGN PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=50 PILOT_PATH_LIMIT=511 PILOT_DEFER_MISSING=1
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX PILOT_GRAFT PILOT_REPLAN
key=$(cut -f1 "$d/$id.sign")
if [[ ${FRESH:-0} == 1 ]];then
    "$p/pilot" "$key" "$@" >plan 2>plan.log
else
    zstd -dc "$d/$id.seed.zst" >plan
fi
"${FINISH:-$p/finish-small}" "$key" plan 123000000 step >stats 2>finish.log
printf '%s\t1\n' "$key" >manifest
"$mail" step <manifest >claim
"$bits" step <manifest |cmp - claim
awk -v k="$key" -v s="$PILOT_SIGN" '$1!=k||NF!=6||$2!=s{exit 1}END{if(NR!=1)exit 1}' claim
cat claim
