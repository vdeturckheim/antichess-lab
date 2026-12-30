#!/usr/bin/env bash
# Reproduce the two g-pawn pilot plans. A plan is not a certificate.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: plan.sh WEEK_BIN HOLD_BIN NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?set WDL to the local table directories}"
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
pilot=$(realpath "$2")/pilot
mkdir "$3"
cd "$3"
k=$(grep 'f7f6$' "$d/../../open")
a=${k}g1e2f6g6e2d4e5d4e3d4g5g4h3h8g4g3
b=${k}g1e2f6g7e2d4e5d4e3d4g5g4
export PILOT_PRUNE=6 WDL_PIECES=6 PILOT_SIDE=white
PILOT_SIGN=-1 SLOW_PAWNS=1 "$pilot" "${a}b4d5" 5 3800000 14 6 >nd5.plan
echo "${b}h3h5" | "$w/check" --positions | "$w/expand" | cut -f1 | sort >legal
[[ $(wc -l <legal) == 9 ]]
for m in g4g3 g7h7 g7h8 g7g8 g7f8 g7f7 g7f6 g7g6 g7h6;do
    k=${b}h3h5${m}
    grep -Fxq "$k" legal
    if [[ $m == g7g6 ]]; then
        PILOT_SIGN=1 SLOW_PAWNS=0 "$pilot" "$k" 5 2600000 14 6
    else
        PILOT_SIGN=1 SLOW_PAWNS=1 "$pilot" "$k" 5 2100000 14 6
    fi
done >rh5.plan
printf '%s\n' "$a" >nd5.root
printf '%s\n' "$b" >rh5.root
