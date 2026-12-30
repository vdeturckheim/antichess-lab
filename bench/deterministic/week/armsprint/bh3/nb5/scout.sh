#!/usr/bin/env bash
# Repeat one of the CUDA screens that supplied the short trees.
set -euo pipefail
export LC_ALL=C
[[ $# == 6 && $4 =~ ^[0-3]$ ]] || { echo 'usage: scout.sh WEEK_TOOLS OWNER SUCCESSORS RANK rd8|d4|f6 NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
u=$(realpath "$3")
r=$4
base=$(head -1 "$d/../residual" |cut -f1)
root=${base}e8d7b5c7c8c7c6d7c7d7
mkdir "$6";cd "$6"
levels=4
early=640000,2600000,9600000
case $5 in
  rd8)
    if ((r<2));then echo "${base}c8d8b5a7";else echo "${base}c8d8b5d6";fi >roots
    first=-1;stride=2;late=180000,1000000,5100000;;
  d4)
    echo "$root" >roots
    first=1;stride=4;late=136000,820000,4300000;;
  f6)
    [[ $r == 2 ]]
    for m in f7f5 f7f6;do echo "${root}d2d4f8h6c1h6$m";done >roots
    first=-1;stride=1;levels=3;early=200000,1200000,5800000;late=26000,145000,760000;;
  *) exit 2;;
esac
"$u" "$first" <roots|sort|awk -v r="$r" -v s="$stride" '(NR-1)%s==r%s' >moves
export SCOUT_POLICY=counter128 SCOUT_PARENTS=0 SCOUT_GROUP=0
for j in $(seq 1 "$levels");do
   if ((j==1));then cp moves todo$j;else
      s=$first;if ((j%2==0));then s=$((-first));fi
      "$u" "$s" <"live$((j-1))"|sort >all$j
      awk -F'\t' '$3!=0' all$j >todo$j
   fi
   if [[ ! -s todo$j ]];then break;fi
   caps=$early
   if ((j>2));then caps=$late;fi
   if ((j==4));then caps=24000,190000,1100000;fi
   /usr/bin/time -f '%e %U %M %x' -o "g$j.time" nice -n14 "$w/scout" "$owner" "$w/check" "$w/bits" "g$j" "$caps" <"todo$j" 2>"g$j.err"||{ tail -c148 "g$j.err";exit 1; }
   awk -F'\t' 'FILENAME==ARGV[1]{s[$1];next}!($1 in s){print $1}' "g$j/signs.tsv" "todo$j" >"live$j"
   wc -l todo$j live$j
   if [[ ! -s live$j ]];then break;fi
done
cp roots parents;cat live? >>parents;cat g?/proofs.tsv >seed
"$w/combine" parents seed >new
cat seed new|awk -F'\t' '!seen[$1]++'>combined
"$w/check" <combined >sign; "$w/bits" <combined|cmp - sign
wc -l sign
