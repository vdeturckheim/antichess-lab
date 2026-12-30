#!/usr/bin/env bash
# Optional rerun against a locally owned, running CUDA service.
set -euo pipefail
[[ $# == 5 ]] || { echo "usage: screen.sh WEEK_BIN SUCCESSORS OWNER RANK NEW_DIR" >&2; exit 2; }
export LC_ALL=C SCOUT_GROUP=0 SCOUT_PARENTS=0 SCOUT_POLICY=counter128 RESIDENT_SLOTS=480000000
w=$(realpath "$1")
u=$(realpath "$2")
owner=$(realpath "$3")
r=$4
[[ $r =~ ^[0-3]$ ]]
mkdir -- "$5"
cd "$5"
move15=xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7f2f3h7h2h1h2b7f3g1f3b8c6b5c6g7g5f3g5a8c8g5f7e8f7h2h6g8h6g2g4h6g4e1f2g4f2e2e4f2e4
move16=${move15}f1a6e4d2c1d2
echo "$move15" |"$u" 1 >all15
echo "$move16" |"$u" -1 |cut -f1 |"$u" 1 >all17
printf '%s\n' "$move16"{f7g6,f7g7}a6c8d8c8 |"$u" 1 >all18
screen(){
    [[ $(wc -l <"all$1") == "$2" ]]
    awk -v r="$r" '(NR-1)%4==r' "all$1" >"todo$1"
    "$w/scout" "$owner" "$w/check" "$w/bits" "run$1" "$3" <"todo$1"
    cat "run$1/rounds.tsv"
}
screen 15 15 14800000
screen 17 59 25400000
screen 18 30 8750000
