#!/usr/bin/env bash
# Repeat one search or complete its saved plan. Always check the new stream.
set -euo pipefail
export LC_ALL=C
test "$#" = 4 || { echo 'usage: regenerate.sh PILOT_BIN MOVE archived|fresh NEW_DIR' >&2; exit 2; }
: "${WDL:?supply absolute antichess WDL and DTZ table directories}"
p=$(realpath "$1")
move=$2
mode=$3
d=$(cd "$(dirname "$0")" && pwd)
key=$(head -1 "$d/roots")$move
read -r label cut cap profile scale paths _ < <(awk -v s="$move" '$1==s && $6>0' "$d/pilots.tsv")
test "$move" = "$label"
mkdir "$4"
cd "$4"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=20 PILOT_DEFER_MISSING=1
case "$mode" in
  archived)
    zstd -qdc "$d/plans.zst" | grep "^$key" >plan
    test "$(wc -l <plan)" = "$paths"
    ;;
  fresh)
    "$p/pilot" "$key" "$cut" "$cap" "$profile" "$scale" >plan 2>pilot.log
    ;;
  *) exit 2 ;;
esac
limit=32500000
if [[ "$move" = f7f6 ]];then limit=64000000;fi
"$p/finish-small" "$key" plan "$limit" built >stats
printf '%s\t1\n' "$key" >manifest
"$p/white/verify" built <manifest >array
"$p/white/verifybits" built <manifest >bitboard
cmp array bitboard
awk -v k="$key" '$1!=k || $2!=1 || NF!=6 {exit 1} END{if (NR!=1)exit 1}' array
cat array
