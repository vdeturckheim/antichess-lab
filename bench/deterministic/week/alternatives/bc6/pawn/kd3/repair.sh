#!/usr/bin/env bash
# Repair a Black pilot that left complete '?' holes. Supply relative or
# absolute paths. Existing data is read-only. The checked output is new.
set -euo pipefail
[[ $# == 6 ]] || { echo 'usage: repair.sh PILOT_DIR KEY PLAN UNFINISHED NEW_DIR STEPS' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
bin=$(realpath "$1")
key=$2
plan=$(realpath "$3")
saved=$(realpath "$4")
mkdir "$5";cd "$5"
export PILOT_SIDE=black PILOT_MERGE=first PILOT_DEFER_MISSING=1
export PILOT_PRUNE=5 PILOT_SIGN=1
: "${WDL:?absolute directories of antichess WDL tables}"
g++ -O3 -std=c++23 -I"$repo" -I"$week" "$here/reopen.cpp" -o reopen
./reopen "$key" <"$saved" >holes
[[ -s holes ]]
bash "$here/build.sh" "$bin" frontier
bash "$here/screen.sh" ./frontier holes repairs 4 2200000 14 4 3 >fix.tsv
cat repairs/*.gaps >missing
[[ ! -s missing ]] || { echo 'unresolved subproblems in missing' >&2; exit 3; }
cat "$plan" repairs/*.plan >combined.plan
PILOT_RESUME_MOVES="$saved" "$bin/finish-small" "$key" combined.plan "$6" candidate
printf '%s\t1\n' "$key" >candidate/manifest
for v in verify verifybits;do "$bin/black/$v" candidate <candidate/manifest >"$v.tsv";done
cmp verify.tsv verifybits.tsv
awk -v k="$key" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' verify.tsv
cat verify.tsv
