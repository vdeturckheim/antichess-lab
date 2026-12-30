#!/usr/bin/env bash
# Recreate one stream from saved candidate paths and local endgame tables.
set -euo pipefail
[[ $# = 3 ]] || { echo "usage: rebuild.sh PILOT_BIN LABEL NEW_DIRECTORY" >&2; exit 2; }
: "${WDL:?export a colon-separated list of local antichess table directories}"
b=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
id=$2
mkdir "$3"
cd "$3"
awk -v id="$id" '$1==id' "$d/proofs.tsv"|cut -f3- >expected
test "$(wc -l <expected)" = 1
key=$(cut -f1 expected)
zstd -qdc "$d/plans.zst"|awk -v id="$id" '$1==id {print $2}' >plan
test -s plan
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1 PILOT_MERGE=first
unset PILOT_REPLAN PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_GRAFT
cap=38500000
if [[ $id == F1 ]];then cap=16800000;fi
"$b/finish-small" "$key" plan "$cap" out >stats
printf '%s\t1\t0\n' "$key" >manifest
"$b/white/verify" out <manifest >sign
"$b/white/verifybits" out <manifest|cmp - sign
cmp expected sign
echo "Two verifiers accepted the regenerated $id"
