#!/usr/bin/env bash
# Count only distinct full histories with two successful replays.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3"
bash "$d/tally.sh" "$w" "$white" base >base.log &
a=$!
bash "$d/two-rooks/replay.sh" "$white" rooks >rooks.sign &
b=$!
bash "$d/h-pawn/replay.sh" "$white" >pawn.log &
c=$!
status=0
for job in "$a" "$b" "$c";do wait "$job" || status=1;done
[[ $status == 0 ]]
cmp base/remaining "$d/coverage/remaining"
awk 'NF!=6 || $2!=1 {exit 1} {print $1}
     END{if(NR!=4)exit 1}' rooks.sign "$d/h-pawn/sign.tsv" >more
sort -u base/wins more >wins
comm -13 base/cpu/legal wins|cmp - /dev/null
comm -23 base/cpu/legal wins >remaining
[[ $(wc -l <wins) == 18 && $(wc -l <remaining) == 8 ]]
wc -l wins remaining
cut -c150- remaining|paste -sd' ' -
