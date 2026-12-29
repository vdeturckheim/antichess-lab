#!/usr/bin/env bash
# Use the previously selected settings on another 1.c4 branch.
# Arguments match validate.sh. ID selects one disjoint worker slice.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
case "${ID:?A-D}" in
    A) slice=0;; B) slice=1;; C) slice=2;; D) slice=3;; *) exit 2;;
esac
mkdir -- "$5"
w=$(realpath "$5")
"$1/frontier" "$p/transfer.roots" |awk 'length($1)==182{print $1}' |sort >"$w/full"
awk '{key=substr($1,1,177); suffix=substr($1,182)
     if(suffix!~/^[bnqrk]$/ || seen[key,suffix]++)exit 1; a[key]++}
     END{if(NR!=750||length(a)!=150)exit 1}' "$w/full"
export INPUT_KEYS=$w/keys
awk -v r="$slice" 'int((NR-1)/5)%4==r' "$w/full" >"$INPUT_KEYS"
export ROOT_COUNT=$((slice<2 ? 190 : 185)) WORKERS=12
echo 'worker,policy,slots,trial,arm,threads,verified,black,white,expanded,wall_us'
rounds=4
if [[ ${DIRECT:-0} == 1 ]];then
    cut -c1-177 "$INPUT_KEYS" |sort -u >"$w/parents"
    INPUT_KEYS=$w/parents
    ROOT_COUNT=$((ROOT_COUNT/5))
    rounds=2
fi
index=0
for ((trial=1; trial<=rounds; trial++));do
    if (((trial==1||trial==4)==(slice%2==0)));then order="cpu gpu";else order="gpu cpu";fi
    for arm in $order;do
        if [[ $arm == cpu ]];then cap=49152;else cap=262144;fi
        dir=$w/$trial.$arm
        index=$((index+1))
        row=$trial
        if ((rounds==2));then row=$index;fi
        ORDER=$arm CAPS=$cap bash "$p/sweep.sh" "$1" "$2" "$3" "$4" bands128 "$dir" >"$dir.csv"
        awk -v trial=$row -F, 'BEGIN{OFS=","}NR==2{$4=trial;print}' "$dir.csv"
        if ((trial>1));then cmp "$w/1.$arm/$cap.1/signs" "$dir/$cap.1/signs";fi
    done
done
if ((rounds==2));then cmp "$w"/1.cpu/*/signs "$w"/1.gpu/*/signs;fi
awk -F'\t' '($1 in vote) && vote[$1]!=$2{exit 1}{vote[$1]=$2}' "$w"/1.*/*/signs
awk -F'\t' '!a[$1]++' "$w"/1.*/*/proofs >"$w/union.tsv"
"$1/check" <"$w/union.tsv" >"$w/verified"
"$4" <"$w/union.tsv" |cmp - "$w/verified"
