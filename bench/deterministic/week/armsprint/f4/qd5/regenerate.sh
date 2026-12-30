#!/usr/bin/env bash
# Optional. Rebuild the strategies from candidate paths and locally held tables.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: regenerate.sh PILOT_BIN WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?export a colon-separated list of absolute table directories}"
b=$(realpath "$1")
w=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$3"
cd "$3"
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14 PILOT_PATH_LIMIT=511 PILOT_MERGE=first
unset PILOT_REPLAN PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_GRAFT
zstd -qdc "$d/plans.zst" >plans
i=0
mkdir stream
while read -r label key _; do
   i=$((i+1))
   awk -v id="$label" '$1==id {print $2}' plans >"$i.plan"
   test -s "$i.plan"
   "$b/finish-small" "$key" "$i.plan" 38500000 "$i.done" >>stats
   ln "$i.done/1.dag" "stream/$i.dag"
   printf '%s\t1\t0\n' "$key" >>manifest
done <"$d/methods.tsv"
"$w/verify-dag" stream <manifest >verified
"$w/verify-dag-bits" stream <manifest|cmp - verified
cmp "$d/sign" verified
echo "Both verifiers accepted $i regenerated strategies"
