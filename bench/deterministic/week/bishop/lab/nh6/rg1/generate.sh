#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: generate.sh WEEK_TOOLS PILOT_TOOLS OWNER NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?supply absolute table directories}"
w=$(realpath "$1")
bin=$(realpath "$2")
owner=$(realpath "$3")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$4";cd "$4"
base=xc2c4b7b5c4b5d7d6b5b6c7b6g2g4c8g4f2f3g4f3g1f3g7g5f3g5h7h5g5f7e8f7e1f2g8h6h1g1
export SCOUT_POLICY=counter128 SCOUT_GROUP=0 SCOUT_PARENTS=0
echo "$base" |"$w/check" --positions |"$w/expand" |
    awk -v OFS='\t' -v b="$base" 'BEGIN{FS=OFS}{print $1,$2,1,1,b}' |sort >front
"$w/scout" "$owner" "$w/check" "$w/bits" wave 430000,1900000,6700000 <front
awk -F'\t' 'FILENAME==ARGV[1]{s[$1];next}$1 in s' "$d/short" wave/proofs.tsv |sort >proofs
"$w/check" <proofs >sign
"$w/bits" <proofs |cmp - sign
awk '$2!=1{exit 1}{print $1}' sign|cmp - "$d/short"
export PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=5 WDL_PIECES=4 PILOT_PATH_LIMIT=511 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14
unset PILOT_RESUME_MOVES
for m in f7g6g1g6 f7g8g1g8 h6g8g1g8;do
    mkdir "$m";cd "$m"
    k=$base$m
    "$bin/pilot" "$k" 4 25700000 14 4 >plan
    "$bin/finish-small" "$k" plan 135000000 built
    for v in verify verifybits;do
        printf '%s\t1\n' "$k"|"$bin/white/$v" built|cmp - "$d/$m/verify"
    done
    zstd -qdc "$d/$m/win.zst" |cmp - built/1.dag
    cd ..
done
echo 'PASS all 18 short wins and three byte-identical streams'
