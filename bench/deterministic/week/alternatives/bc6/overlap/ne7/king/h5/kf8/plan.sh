#!/usr/bin/env bash
# Emit proposed plans from fresh four-piece searches. WDL is used here
# only, never in the independent proof replays.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: plan.sh HOLD_BIN NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?set WDL to the local table directories}"
d=$(cd "$(dirname "$0")" && pwd)
pilot=$(realpath "$1")/pilot
mkdir "$2"
cd "$2"
export PILOT_SIGN=1 PILOT_SIDE=white PILOT_PRUNE=6 WDL_PIECES=6
k=$(grep 'f7f8$' "$d/../open")
b=${k}g1e2
for reply in f8e8 e5e4 f8g8;do
    slots=6400000
    if [[ $reply == f8e8 ]];then slots=1800000;fi
    echo "${b}${reply}" >>three.keys
    SLOW_PAWNS=0 "$pilot" "${b}${reply}" 4 "$slots" 14 6
done >three.plan
# Failed shallow cases are retried without the quiet-pawn restriction.
for reply in h3h2 e5e4 f8g8 f8e8 f8e7 f8f7 f8g7;do
    case $reply in
        e5e4|f8g8|f8g7) slots=6800000; mode=0 ;;
        *) slots=1700000; mode=1 ;;
    esac
    SLOW_PAWNS=$mode "$pilot" "${b}g5g4b4d5g4h3b8c7${reply}" 4 "$slots" 14 6
done >split.plan
printf '%s\n' "$b" >three.root
printf '%s\n' "${b}g5g4" >split.root
