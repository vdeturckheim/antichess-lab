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
k=$(grep 'f7g8$' "$d/../open")
b=${k}g1e2
for reply in g5g4b4c6g4h3c6e5{g8h8,g8f8,g8f7,g8g7,g8h7} g8h8 g8f8 g8h7 e5e4;do
    case $reply in
        g5*g8h8|g5*g8h7) slots=4700000;mode=0 ;;
        g5*) slots=1250000;mode=1 ;;
        e5e4) slots=6500000;mode=0 ;;
        *) slots=2020000;mode=1 ;;
    esac
    echo "${b}${reply}" >>keys
    SLOW_PAWNS=$mode "$pilot" "${b}${reply}" 4 "$slots" 14 6
done >plan
