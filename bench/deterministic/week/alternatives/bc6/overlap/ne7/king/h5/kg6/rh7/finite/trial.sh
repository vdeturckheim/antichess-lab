#!/usr/bin/env bash
# Optional search example with the shorter six-piece proposal as move hints.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: trial.sh PILOT_BIN GUIDED_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?use absolute table directories}"
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
g=$(realpath "$2")
mkdir -- "$3"
cd "$3"
k=$(cut -f1 "$d/sign")h3h7g6h7b8c7h7h6
zstd -qdc "$d/../compact/short.zst" |grep "^$k" >paths
[[ $(wc -l <paths) == 326 ]]
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES
export PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=4 PILOT_PRUNE=6
export PILOT_MODE=order PILOT_GUIDE=$PWD/paths
export PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=22 PILOT_PATH_LIMIT=511
"$g/guided" "$k" 4 44000000 13 4 >plan 2>plan.log
"$b/finish-small" "$k" plan 135000000 built >completion 2>completion.log
printf '%s\t1\n' "$k" >request
for v in verify verifybits;do "$b/white/$v" built <request >"$v";done
cmp verify verifybits
cmp request <(cut -f1,2 verify)
cat verify
