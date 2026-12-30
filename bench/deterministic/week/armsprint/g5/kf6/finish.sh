#!/usr/bin/env bash
# Repeat completion from the fixed candidate histories using local tables.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: WDL=... finish.sh FINISH_SMALL WHITE_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath "$2")
f=$(realpath "$1")
mkdir -- "$3"
cd "$3"
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_REPLAN PILOT_REPLAN_QUIET PILOT_GRAFT
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first
export PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=20 WDL_PIECES=6
k=$(head -1 "$d/../rxb1/roots")
zstd -qdc "$d/../rc8/extra/e6.zst" >donor
export PILOT_DONOR_KEY=${k}e7e6 PILOT_DONOR_MOVES=$PWD/donor
zstd -qdc "$d/plan.zst" >plan
[[ $(wc -l <plan) == 104771 ]]
"$f" "${k}e7f6" plan 68000000 built >stats
printf '%se7f6\t1\n' "$k" >manifest
"$v/verify" built <manifest >array &
pid=$!
"$v/verifybits" built <manifest >bits
wait "$pid"
cmp array bits
awk -v k="${k}e7f6" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' array
cut -f2- array
