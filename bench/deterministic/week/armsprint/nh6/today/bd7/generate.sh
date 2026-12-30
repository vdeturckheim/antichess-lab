#!/usr/bin/env bash
# Optional search reproduction, separate from verification.
set -euo pipefail
export LC_ALL=C
: "${WDL:?provide the local table directories}"
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$1")
[[ "$2" =~ ^[A-Za-z0-9]+$ ]]
src=$d/$2
mkdir -- "$3"
cd "$3"
read -r engine side sign cut slots profile scale < <(sed -n '2p' "$src/results")
key=$(cut -f1 "$src/sign")
export PILOT_SIDE=$side PILOT_SIGN=$sign PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=50 PILOT_DEFER_MISSING=1
unset PILOT_GRAFT PILOT_MERGE PILOT_REPLAN PILOT_RESUME_PREFIX PILOT_RESUME_MOVES
if [[ ${FRESH:-0} == 1 ]];then
    "$p/$engine" "$key" "$cut" "$slots" "$profile" "$scale" >plan
else
    zstd -dc "$src/seed.zst" >plan
fi
"${FINISH:-$p/finish-small}" "$key" plan 123000000 step >stats
printf '%s\t1\n' "$key" >manifest
"$p/$side/verify" step <manifest >result
"$p/$side/verifybits" step <manifest |cmp - result
awk -v k="$key" -v s="$sign" 'NF!=6||$1!=k||$2!=s{exit 1}END{if(NR!=1)exit 1}' result
cat result
