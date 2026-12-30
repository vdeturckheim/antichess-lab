#!/usr/bin/env bash
# Optional new search. Independent verification of archived results has no WDL dependency.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
m=$1
p=$(realpath "$2")
mkdir -- "$3"
cd "$3"
: "${WDL:?set WDL to your local table path}"
[[ $m =~ ^[a-h][1-8][a-h][1-8]$ ]]
grep -qx "$m win" "$d/attempts"
key=$(cut -f1 "$d/data/$m.sign")
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_GRAFT PILOT_REPLAN
if [[ ${FRESH:-0} == 1 ]];then
    read slots profile scale < <(awk -v k="$key" '$1==k&&$2=="pilot"&&$3=="white"&&$9=="0"{print $6,$7,$8;exit}' "$d/pilot.tsv")
    "$p/pilot" "$key" 4 "$slots" "$profile" "$scale" >seed 2>seed.log
else
    zstd -qdc "$d/seeds/$m.zst">seed
fi
printf '%s\t1\n' "$key" >manifest
# Local table coverage affects the work and the selected strategy. The
# history and the required result stay fixed across completion attempts.
for depth in 14 28 56 91;do
    export PILOT_RESET_DEPTH=$depth
    if "$p/finish-small" "$key" seed 150000000 "$depth" >"$depth.stats" 2>"$depth.log";then
        "$p/white/verify" "$depth" <manifest >mail
        "$p/white/verifybits" "$depth" <manifest|cmp - mail
        awk -v k="$key" '$1!=k || $2!=1 || NF!=6{exit 1}END{if(NR!=1)exit 1}' mail
        cat mail
        exit 0
    fi
    unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX
    if [[ -s $depth/unfinished ]];then
        export PILOT_RESUME_MOVES=$PWD/$depth/unfinished
    elif [[ -s $depth/prefix ]];then
        export PILOT_RESUME_PREFIX=$PWD/$depth/prefix
    else
        cat "$depth.log" >&2
        exit 1
    fi
done
echo 'Completion exhausted. No verdict.' >&2
exit 1
