#!/usr/bin/env bash
# Compare the table exit threshold on one target and search weights on another.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: compare.sh PILOT_BIN SUCCESSFUL_REGEN_DIR NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$1")
g=$(realpath "$2")
test -f "$g/VERIFIED"
mkdir "$3";cd "$3"
export WDL=$g/input WDL_PIECES=6 PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14
while read -r k tail limit slots profile scale;do
    tag=$tail.$limit.$profile
    mkdir "$tag"
    code=0
    "$p/pilot" "$k" "$limit" "$slots" "$profile" "$scale" >"$tag/plan" 2>"$tag/pn" || code=$?
    if (( code ));then
        grep -q '^no usable strategy at node' "$tag/pn"
        status=open
    else
        "$p/finish-small" "$k" "$tag/plan" 900000 "$tag/out" >"$tag/calls" 2>"$tag/flog" || code=$?
        if ((code==2));then
            grep -q 'after 900001 steps' "$tag/flog"
            status=budget
        else
            test "$code" = 0
            cmp "$g/$tail/out/1.dag" "$tag/out/1.dag"
            status=identical
        fi
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$tag" "$slots" "$scale" "$status" "$(head -1 "$tag/pn")" "$(tail -1 "$tag/pn")" >>outcomes
done < <(awk 'NR==1{print $1,"b2a1 3 32500000 16 4";print $1,"b2a1 4 32500000 16 4"}NR==3{print $1,"b2c1f7d6c1d2 3 30600000 13 10";print $1,"b2c1f7d6c1d2 3 30600000 16 4"}' "$d/wins")
cat outcomes
