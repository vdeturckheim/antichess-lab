#!/usr/bin/env bash
# Optional regeneration. Offline verification uses replay.sh.
set -euo pipefail
export LC_ALL=C
: "${WDL:?provide absolute local WDL and DTZ directories}"
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$1")
id=$2
grep -Fxq "$id" "$d/graphs"
src="$d/$id"
[[ $id != Ad8c8 ]] || src="$d/../bd7/Ad8c8"
mkdir -- "$3"
cd "$3"
k=$(cut -f1 "$src/sign")
read -r engine color sign cutoff slots profile scale < <(sed -n '2p' "$src/results")
export PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=50
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX PILOT_MERGE PILOT_REPLAN PILOT_GRAFT
budget=123000000
if [[ $id == Qd7 ]];then export PILOT_RESET_DEPTH=14;budget=61000000;fi
if [[ ${FRESH:-0} == 1 ]];then
   "$p/$engine" "$k" "$cutoff" "$slots" "$profile" "$scale" >plan
else
   zstd -dc "$src/seed.zst" >plan
fi
rc=0
"${FINISH:-$p/finish-small}" "$k" plan "$budget" out >stats ||rc=$?
if [[ $id == WFR && $rc == 3 ]];then
    mv out first
    export PILOT_RESUME_MOVES="$PWD/first/unfinished" PILOT_RESET_DEPTH=98
    "${FINISH:-$p/finish-small}" "$k" plan "$budget" out >>stats
elif [[ $rc != 0 ]];then exit "$rc";fi
printf '%s\t1\n' "$k" >manifest
"$p/white/verify" out <manifest >sign
"$p/white/verifybits" out <manifest|cmp - sign
awk -v k="$k" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' sign
cat sign
