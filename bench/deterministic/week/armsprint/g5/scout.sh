#!/usr/bin/env bash
# Repeat the four CUDA layers below 9...g5.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: scout.sh WEEK_TOOLS OWNER NEW_DIRECTORY' >&2;exit 2; }
w=$(realpath "$1")
owner=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../..")
mkdir "$3"
cd "$3"
parent=$(cat "$d/../nh6/key")
key=${parent}g7g5
g++ -O3 -std=c++23 -I"$repo" "$d/../../b6/reorder/successors.cpp" -o successors
u=./successors;echo "$key"|"$u" 1|sort >moves
export SCOUT_POLICY=counter128 SCOUT_PARENTS=0 SCOUT_GROUP=0
for j in {1..4};do
   if ((j==1));then cp moves todo$j;else
      s=1;if ((j%2==0));then s=-1;fi
      "$u" "$s" <"live$((j-1))"|sort >all$j
      awk -F'\t' '$3!=0' all$j >todo$j
   fi
   if [[ ! -s todo$j ]];then break;fi
   caps=640000,2600000,9600000
   if ((j>2));then caps=136000,820000,4300000;fi
   if ((j==4));then caps=24000,190000,1100000;fi
   /usr/bin/time -f '%e %U %M %x' -o "g$j.time" nice -n14 "$w/scout" "$owner" "$w/check" "$w/bits" "g$j" "$caps" <"todo$j" 2>"g$j.err"||{ tail -c148 "g$j.err";exit 1; }
   awk -F'\t' 'FILENAME==ARGV[1]{s[$1];next}!($1 in s){print $1}' "g$j/signs.tsv" "todo$j" >"live$j"
   wc -l todo$j live$j
   if [[ ! -s live$j ]];then break;fi
done
echo "$key">parents;cat live? >>parents;cat g?/proofs.tsv >seed
"$w/combine" parents seed >new
cat seed new|awk -F'\t' '!seen[$1]++'>combined
"$w/check" <combined >sign; "$w/bits" <combined|cmp - sign
awk -F'\t' '(length($1)==77||length($1)==85||length($1)==89)&&$2==1{print $1}' sign |sort >actual
cut -f1 "$d/gpu.sign" |sort >reference
comm -3 actual reference >changed
wc -l actual reference changed
