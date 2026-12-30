#!/usr/bin/env bash
# Try each immediate legal child of the unresolved cut. A second pass
# visits children of the still-unclassified moves, then folds toward 2.d4.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=counter128
[[ $# == 6 && $4 =~ ^[0-3]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
fold=$(realpath "$5")
permit=$6
[[ $permit == search || $permit == replay ]]
if [[ $permit == replay ]];then data="$d/data/$4";fi
mkdir "$3";cd "$3"
awk -v r="$4" '(NR-1)%4==r' "$d/queue" >keys
cp keys pending
: >all
dual(){
    if [[ -s $1 ]];then
        "$w/check" <"$1" >"$1.sign"
        "$w/bits" <"$1" |cmp - "$1.sign"
    else : >"$1.sign";fi
}
for level in 1 2;do
   "$w/check" --positions <pending |"$w/expand"|cut -f1 |"$w/join" --safe >"children$level"
   if [[ $permit == search ]];then
       "$w/check" --positions <"children$level" |awk '{print $0"\t"($3=="b"?1:-1)}' >tasks
       "$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/run$level" 96000,640000,4100000 <tasks
       cp "run$level/proofs.tsv" "leaves$level"
       cp "run$level/rounds.tsv" "cost$level"
   else
       zstd -qdc "$data/leaves$level.zst" >"leaves$level"
       cp "$data/cost$level" .
   fi
   dual "leaves$level"
   awk -v n="$(wc -l <"children$level")" -v p="$(wc -l <"leaves$level")" '
       NR==2&&$4!=n{exit 1}NR>1{v+=$6}END{if(NR<2||v!=p)exit 1}' "cost$level"
   awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)||seen[$1]++{exit 1}' "children$level" "leaves$level.sign"
   awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)' "leaves$level.sign" "children$level" >pending
   cat "leaves$level" >>all
   "$fold" xc2c4b8c6d2d4 black keys "parents$level" <all >"summary$level"
   dual "parents$level"
   awk 'FILENAME==ARGV[1]{s[$1];next}$1 in s' keys "parents$level.sign" >"resolved$level"
   wc -l "children$level" "leaves$level" "parents$level" "resolved$level"
   cat "summary$level"
done
touch COMPLETE
