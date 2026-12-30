#!/usr/bin/env bash
# Re-run the CUDA screens and the two promising knight branches.
set -euo pipefail
export LC_ALL=C SCOUT_POLICY=counter128 SCOUT_PARENTS=0 SCOUT_GROUP=0
[[ $# == 4 && $3 =~ ^[0-3]$ ]] || { echo "usage: regenerate.sh TOOLS OWNER RANK NEW_DIRECTORY" >&2; exit 2; }
w=$(realpath "$1")
owner=$(realpath "$2")
r=$3
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$4"
cd "$4"
work=$PWD
bash "$d/run.sh" "$w" "$owner" "$r" swap
u=$work/swap/successors
root=$(cat "$d/../open.txt")
path15=${root:0:89}g1f3g7g5f3g5h7h6g5f7e8f7

function searchLayers {
    local first=$1 j sign caps i
    for ((j=first;j<=4;j++));do
        if ((j>1)); then
            sign=1
            if ((j%2));then sign=-1;fi
            "$u" "$sign" <"live$((j-1))" |sort >"possible$j"
            awk -F'\t' '$3!=0' "possible$j" >"todo$j"
        fi
        # Keep empty layers valid if the scout closes an entire tier.
        if [[ ! -s todo$j ]];then
            mkdir "g$j"
            : >"g$j/proofs.tsv"
            : >"live$j"
            continue
        fi
        if ((first==2));then
            caps=192000,1400000,5600000
            if ((j==4));then caps=58000,500000,2600000;fi
        else
            caps=390000,1900000,8300000
            if [[ $PWD == "$work/still" ]];then caps=196000,1200000,6400000;fi
            if ((j==3));then caps=136000,740000,3200000;fi
            if ((j==4));then
                caps=38000,260000,1740000
                if [[ $PWD == "$work/still" ]];then caps=30000,210000,1300000;fi
            fi
        fi
        /usr/bin/time -f '%e %U %M %x' -o "g$j.time" nice -n14 "$w/scout" "$owner" "$w/check" "$w/bits" "g$j" "$caps" <"todo$j" 2>"g$j.err"
        awk -F'\t' 'FILENAME==ARGV[1]{s[$1];next}!($1 in s){print $1}' "g$j/signs.tsv" "todo$j" >"live$j"
    done
    if ((first==2));then return 0;fi
    cut -f1 todo1 >parents
    cat live{1,2,3} >>parents
    cat g{1,2,3,4}/proofs.tsv >initial
    "$w/combine" parents initial >gained
    cat initial gained|awk -F'\t' '!seen[$1]++' >all
    "$w/check" <all >sign
    "$w/bits" <all |cmp - sign
    for j in 1 2 3;do
        i=$((j+1))
        awk -F'\t' -v OFS='\t' 'FILENAME==ARGV[1]{s[$1]=$2;next}
          FILENAME==ARGV[2]{n[$5]++;w[$5]+=(s[$1]==1);b[$5]+=(s[$1]==-1);next}
          {print $1,0+s[$1],n[$1]+0,w[$1]+0,b[$1]+0,n[$1]-w[$1]-b[$1]}' sign "possible$i" "todo$j" >"report$j"
    done
}

mkdir pivot fork still
cd pivot
"$u" -1 <"$d/rank$r/entry" |awk -F'\t' '$3!=0{print $1}' >live1
searchLayers 2
if ((r==2));then
    "$w/jobs/split" "$(cat "$d/rank2/entry")" white 4000000 14 5 9 direct.gaps >asjson 2>direct.log
    test ! -s direct.gaps
fi
cd ../fork
echo "$path15" |"$u" -1 |sort |awk -F'\t' -v r="$r" '(NR-1)%4==r && $3!=0' >todo1
searchLayers 1
cd ../still
case $r in 0) m=d2c1;;1) m=d2e1;;2) m=d2c3;;3) m=d2d1;;esac
key=${path15}${m}a5a4b2b3a4b3
if ((r==2));then key=$(cat "$d/counter/entry");fi
echo "$key" |"$u" -1 |sort |awk -F'\t' '$3!=0' >todo1
searchLayers 1
cd ..
mkdir -p publish
cd publish
case "$r" in
  0) stem=d2c1;;
  1) stem=d2e1;;
  2) stem=none;;
  3) stem=d2d1;;
esac
base=${root:0:89}
sp=${base}g1f3
mid=${sp}g7g5f3g5
late=${mid}h7h6g5f7e8f7
: >extra
if [[ $r = 2 ]];then
   awk -v k="$sp" 'index($1,k)==1 && length($1)==97' ../swap/after.trees >>extra
   cat ../pivot/asjson >>extra
fi
if [[ $r = 3 ]];then
   awk -v k="$mid" 'index($1,k)==1 && length($1)==105' ../pivot/g2/proofs.tsv >>extra
   awk -v k="${late}b2b4" -v m="${late}b2b4a5b4" 'index($1,k)==1&&length($1)==121&&$1!=m || index($1,m)==1&&length($1)==129&&substr($1,122,4)~/^d2(c1|d1|e1)$/' ../fork/all >>extra
fi
if [[ $stem != none ]];then
  awk -v k="${late}$stem" 'index($1,k)==1&& (length($1)==121 || (length($1)==129 && substr($1,118,8)=="a5a4b2b4"))' ../fork/all >>extra
fi
"$w/check" <extra >checked;"$w/bits" <extra|cmp - checked
awk '$2!=1{exit 1}' checked
zstd -qdc "$d/rank$r/trees.zst" |cut -f1 |sort >expected
cut -f1 checked |sort |cmp - expected
zstd -q -5 -c extra >trees.zst
du -h trees.zst
