#!/usr/bin/env bash
# Optional local experiment using one's own antichess WDL/DTZ.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: regenerate.sh PILOT_BUILD LABEL NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?supply colon-separated absolute WDL and DTZ directories}"
p=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
name=$2
mkdir "$3"
cd "$3"
awk -v id="$name" '$1==id' "$d"/{first,second,third}.tsv |cut -f2- >expected
[[ $(wc -l <expected) == 1 ]]
key=$(cut -f1 expected)
zstd -qdc "$d/plans.zst"|awk -v id="$name" '$1==id{print $2}' >plan
test -s plan
printf '%s\t1\t0\n' "$key" >manifest
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_GRAFT PILOT_REPLAN PILOT_MERGE
case "$name" in KG|BH|HF|DF|NM*|DU) export PILOT_MERGE=first;; esac
"$p/finish-small" "$key" plan 45000000 out >stats
"$p/white/verify" out <manifest >sign
"$p/white/verifybits" out <manifest|cmp - sign
cmp expected sign
echo "PASS both replay checks and matching counts"
