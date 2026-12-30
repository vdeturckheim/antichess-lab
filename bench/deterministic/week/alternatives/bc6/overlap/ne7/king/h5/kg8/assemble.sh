#!/usr/bin/env bash
# Regenerate a proposed parent from an existing, decoded Kf6 stream,
# a guide build and the local tables. Check the result independently.
set -euo pipefail
export LC_ALL=C
[[ $# == 6 ]] || { echo 'usage: assemble.sh HOLD_BIN PLAN_DIR Kf6_STREAM H2_STREAM CHECKED_Kg8_STREAM NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?set WDL to the local table directories}"
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../../../..")
repo=$(realpath "$week/../../..")
p=$week/recovery/strike/ten-g3/pilot
hold=$(realpath "$1")
plans=$(realpath "$2")
source=$(realpath "$3")
h2=$(realpath "$4")
checked=$(realpath "$5")
mkdir "$6"
cd "$6"
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" -I"$week" -I"$p" \
    "$d/../kf6/race/recover.cpp" -o recover
export PILOT_SIGN=1 PILOT_SIDE=white PILOT_PRUNE=6 WDL_PIECES=6 PILOT_MERGE=first
unset PILOT_GRAFT PILOT_REPLAN PILOT_RESUME_MOVES PILOT_RESUME_PREFIX
k=$(grep 'f7f6$' "$d/../open")
r=$(grep 'f7g8$' "$d/../open")
for sq in f7 g7;do echo "${k}g1e2f6${sq}";done >donors
./recover "$k" "$source" borrowed <donors >borrowed.tsv
cut -f1 borrowed.tsv | cmp - donors
"$hold/forest" "${r}g1e2" "$plans/plan" 10300000 cases <"$plans/keys" >forest.tsv
awk '$2!=1{exit 1}END{if(NR!=9)exit 1}' forest.tsv
{
    printf '%s\tborrowed/1.dag\n' "${r}g1e2g8f7"
    printf '%s\tborrowed/2.dag\n' "${r}g1e2g8g7"
    awk '{print $1 "\tcases/" NR ".dag"}' "$plans/keys"
    printf '%s\t%s\n' "${r}g1e2g5g4b4c6g4h3c6e5h3h2" "$h2"
} >inputs
"$hold/merge" "$r" candidate <inputs
cmp "$checked" candidate/1.dag
