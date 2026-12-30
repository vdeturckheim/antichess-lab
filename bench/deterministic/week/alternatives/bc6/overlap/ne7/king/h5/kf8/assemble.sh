#!/usr/bin/env bash
# Regenerate a proposed parent from an existing, decoded Kf6 stream,
# a guide build and the local tables. Check the result independently.
set -euo pipefail
export LC_ALL=C
[[ $# == 5 ]] || { echo 'usage: assemble.sh PILOT_BIN HOLD_BIN PLAN_DIR Kf6_STREAM NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?set WDL to the local table directories}"
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../../../..")
repo=$(realpath "$week/../../..")
p=$week/recovery/strike/ten-g3/pilot
bin=$(realpath "$1")
hold=$(realpath "$2")
plans=$(realpath "$3")
source=$(realpath "$4")
mkdir "$5"
cd "$5"
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" -I"$week" -I"$p" \
    "$d/../kf6/race/recover.cpp" -o recover
export PILOT_SIGN=1 PILOT_SIDE=white PILOT_PRUNE=6 WDL_PIECES=6 PILOT_MERGE=first
unset PILOT_GRAFT PILOT_REPLAN PILOT_RESUME_MOVES PILOT_RESUME_PREFIX
k=$(grep 'f7f6$' "$d/../open")
r=$(grep 'f7f8$' "$d/../open")
for sq in f7 g7 e7;do echo "${k}g1e2f6${sq}";done >donors
./recover "$k" "$source" borrowed <donors >borrowed.tsv
cut -f1 borrowed.tsv | cmp - donors
"$hold/forest" "$(cat "$plans/three.root")" "$plans/three.plan" \
    6700000 three <"$plans/three.keys" >forest.tsv
awk '$2!=1{exit 1}END{if(NR!=3)exit 1}' forest.tsv
PILOT_DEFER_MISSING=1 "$bin/finish" "$(cat "$plans/split.root")" \
    "$plans/split.plan" 24500000 split
{
    i=0
    for sq in f7 g7 e7;do
        i=$((i+1))
        printf '%s\tborrowed/%d.dag\n' "${r}g1e2f8${sq}" "$i"
    done
    awk '{print $1 "\tthree/" NR ".dag"}' "$plans/three.keys"
    printf '%s\tsplit/1.dag\n' "${r}g1e2g5g4"
} >inputs
"$hold/merge" "$r" candidate <inputs
ln candidate/1.dag candidate/2.dag
cut -f1,2 "$d/sign.tsv" >manifest
for v in verify verifybits;do
    "$bin/white/$v" candidate <manifest >"$v"
done
cmp verify verifybits
cat verify
