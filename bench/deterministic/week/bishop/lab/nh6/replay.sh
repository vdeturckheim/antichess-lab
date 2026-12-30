#!/usr/bin/env bash
# Check a Black strategy on a subset of White replies. Optional rerun
# uses a CUDA scout for the short wins and four targeted CPU searches.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || $# == 3 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_OUTPUT [OWNER]' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
if [[ $# == 3 ]];then owner=$(realpath "$3");fi
mkdir "$2";cd "$2"
parent=xc2c4b7b5c4b5d7d6b5b6c7b6g2g4c8g4f2f3g4f3g1f3g7g5f3g5h7h5g5f7e8f7e1f2g8h6
echo "$parent" |"$w/check" --positions |"$w/expand"|sort >expanded
cut -f1 expanded >legal
[[ $(wc -l <legal) == 25 ]]
zstd -qdc "$d/proofs.zst" >trees
verify(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1"|cmp - "$1.sign"
    awk 'NF!=3||$2!=1{exit 1}{sum+=$3}END{if(NR!=21||sum!=31528)exit 1}' "$1.sign"
    cmp "$1.sign" "$d/sign"
    awk '{print $1}' "$1.sign" >wins
    sort -cu wins
    comm -13 legal wins >wrong
    [[ ! -s wrong ]]
    comm -23 legal wins |cmp - "$d/open"
}
verify trees
[[ $# == 3 ]] || { echo 'PASS 21 Black wins, four open';exit; }
# Rebuild the 17 small wins in one fresh batch independently of the
# larger original search. A different valid proof can have a new size.
awk -F'\t' -v OFS='\t' 'FILENAME==ARGV[1]{need[$1];next}$1 in need{print $1,$2,1,1,substr($1,1,length($1)-4)}' "$d/keys" expanded >targets
export SCOUT_GROUP=0 SCOUT_PARENTS=0 SCOUT_POLICY=counter128
"$w/scout" "$owner" "$w/check" "$w/bits" gpu 1080000,5500000,23600000 <targets
awk -F'\t' '$2!=1{exit 1}{print $1}' gpu/signs.tsv |sort|cmp - "$d/keys"
mkdir jobs
cat "$d"/cpu?.csv|cut -d, -f1 >cpu
while read -r k;do
    "$w/jobs/split" "$k" black 11600000 12 6 8 "jobs/$k.open" >"jobs/$k.tree"
    [[ ! -s jobs/$k.open ]]
done <cpu
cat gpu/proofs.tsv jobs/*.tree|sort >rerun
"$w/check" <rerun >rerun.sign
"$w/bits" <rerun|cmp - rerun.sign
awk '$2!=1{exit 1}{print $1}' rerun.sign |cmp - wins
echo 'PASS 21 Black wins rediscovered'
