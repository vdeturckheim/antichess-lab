#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 5 ]] || { echo 'usage: run.sh PILOT_DIR GUIDED_DIR MOVE direct|follow|order NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
g=$(realpath "$2")
m=$3
[[ $m =~ ^(f7g7|f7g8|f7f8|f7e8|f7g6|h7h5|h7h6)$ ]] || exit 2
: "${WDL:?provide the absolute antichess table path or colon-separated list}"
mkdir -- "$5"
cd "$5"
unset PILOT_MODE PILOT_GUIDE PILOT_RESUME_MOVES
export PILOT_SIGN=1 PILOT_SIDE=white PILOT_PRUNE=6 WDL_PIECES=4
export PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=22 PILOT_PATH_LIMIT=511
key=$(head -1 "$d/../tips.txt"|cut -c1-149)$m
case $4 in
    direct) exe=$b/pilot ;;
    follow|order)
        exe=$g/guided
        zstd -qdc "$d"/results/*/"$m".seed.zst >seed
        export PILOT_GUIDE=$PWD/seed PILOT_MODE=order
        if [[ $4 == follow ]];then export PILOT_MODE=fix;fi ;;
    *) exit 2 ;;
esac
timed() {
   local label=$1
   shift
   /usr/bin/time -o "$label.time" -f '%e %U %M %x' "$@" 2>"$label.log"
}
timed pilot "$exe" "$key" 4 46800000 13 4 >plan || {
    echo 'No complete plan. Inspect pilot.log. The outcome remains unknown from this run.' >&2
    exit 1
}
timed completion "$b/finish-small" "$key" plan 135000000 built >stats
printf '%s\t1\n' "$key" >request
for v in verify verifybits;do timed "$v" "$b/white/$v" built <request >"$v";done
cmp verify verifybits
cmp request <(cut -f1,2 verify)
cat verify
