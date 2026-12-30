#!/usr/bin/env bash
# Paired search at 31...Kf6, then reuse the guide at two close exits.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: test.sh PILOT_BIN EXPERIMENT_BIN NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?Set WDL to the local antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
testbin=$(realpath "$2")
mkdir "$3"
cd "$3"
export PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1
unset RESUME_DIR PILOT_MERGE
r=$(cut -f1 "$d/f7.tsv")
k=${r}e2d4e5d4e3d4f7f6
check(){
    for v in verify verifybits; do
        "$bin/white/$v" "$1" <"$1/manifest" >"$1/$v"
    done
    cmp "$1/verify" "$1/verifybits"
    awk '$2!=1{exit 1}END{if(!NR)exit 1}' "$1/verify"
}
for mode in 0 1; do
    SLOW_PAWNS=$mode "$testbin/pilot" "$k" 4 2800000 14 6 >"$mode.plan" 2>"$mode.log"
    "$bin/finish" "$k" "$mode.plan" 5200000 "proof$mode" >"$mode.cost"
    printf '%s\t1\n' "$k" >"proof$mode/manifest"
    check "proof$mode"
    cat "$mode.cost" "proof$mode/verify"
done
s=${r%f6f7}f6g6e2d4e5d4e3d4g5g4h3h8
printf '%s\n' "${s}g6h6" "${s}g6h7" >sample
while read -r k;do SLOW_PAWNS=0 "$testbin/pilot" "$k" 4 240000 14 6;done <sample >exits
PILOT_MERGE=first "$testbin/forest" "${r%f6f7}" exits 16500000 roots <sample >metrics
awk '$2!=1{exit 1}END{if(NR!=2)exit 1}' metrics
awk '{print $1 "\t1"}' sample >roots/manifest
check roots
cat metrics roots/verify
