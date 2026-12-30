#!/usr/bin/env bash
# Derive the exact open histories under the proposed moves. The separate
# replay script checks every finite strategy named by the manifest.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
moves(){
    echo "$1"|"$w/check" --positions|"$w/expand"|cut -f1|sort
}
k=$(cat "$p/../root")g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2c1d2g6e7g5g6
z=${k}h7g6d2h6g7h6c4c5
moves "$k" |cmp - <(printf '%s\n' "$k"{e7g6,h7g6})
moves "${k}h7g6d2h6" |cmp - <(echo "${k}h7g6d2h6g7h6")
moves "$z" >black24
moves "${z}e7d5" |cmp - <(echo "${z}e7d5e4d5")
moves "${z}e7d5e4d5" >black25
[[ $(wc -l <black24) == 16 && $(wc -l <black25) == 13 ]]
{ echo "${k}e7g6";grep -vx "${z}e7d5" black24;printf '%s\n' "${z}e7d5e4d5"{e5e4,g6g5}; } |
    sort|cmp - <(cut -f1 "$p/manifest"|sort)
comm -23 black25 <(cut -f1 "$p/manifest"|sort) >open
[[ $(wc -l <open) == 11 ]]
for lane in host device;do
    "$w/check" <"$p/checked/$lane.tsv" >"$lane.signs"
    "$w/bits" <"$p/checked/$lane.tsv" |cmp - "$lane.signs"
    awk '$2!=1{exit 1}{print $1}' "$lane.signs" |sort >"$lane.keys"
    printf '%s\n' "${z}e7d5e4d5"{c7c6,c8b8,c8d8,c8f8}|cmp - "$lane.keys"
done
moves "${z}e7d5e4d5c8b8b4b5" |cmp - <(echo "${z}e7d5e4d5c8b8b4b5b8b5")
comm -23 open device.keys >remaining
[[ $(wc -l <remaining) == 7 ]]
cut -d, -f1 "$p/checked/cpu.csv" |sort |cmp - open
cut -f1 "$p/checked/scores.tsv" |sort |cmp - open
# The winning line ends with a blocked white pawn, a stalemate victory.
suffix=$(awk '$1~/c8b8$/ {print $2}' "$p/checked/device.tsv" |grep -oE '"move":"[^"]+"'|cut -d'"' -f4|paste -sd '' -)
terminal=${z}e7d5e4d5c8b8$suffix
echo "$terminal" |"$w/check" --positions |cut -f2 |cmp - <(echo '8/p1p5/2P3pp/8/r4p2/8/8/8 w - - 0 34')
moves "$terminal" |cmp - /dev/null
