#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || exit 2
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
k=$(cut -f1 "$d/../kc7/eighth.tsv")
[[ $k == *f7g6e3e4g5g4g1e2g4h3b8c7g6g7 ]]
root=${k%e3e4g5g4g1e2g4h3b8c7g6g7}
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
test "$(wc -l <legal)" == 23
for i in {0..3};do
    src=$d/rank$i
    awk -v r="$i" '(NR-1)%4==r' legal |cmp - <(cut -f1 "$src/29.tsv")
    offer=${root}h3h$((4+i))
    capture=g6h$((4+i))
    if ((i==0));then capture=g5h4;fi
    echo "$offer" |"$w/check" --positions |"$w/expand" |cut -f1 |cmp - <(echo "$offer$capture")
    echo "$offer$capture" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >"legal$i"
    test "$(wc -l <"legal$i")" == 15
    cmp "legal$i" <(cut -f1 "$src/30.tsv")
    for turn in 29 30;do
        awk '$5!=0&&$5!=1{exit 1}$5==1{print $1}' "$src/$turn.tsv" >>claims
        zstd -qdc "$src/$turn.zst" >>trees
    done
done
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
awk 'NF!=3||$2!=1||seen[$1]++{exit 1}{print $1}END{if(NR!=42)exit 1}' sign |sort >won
sort claims |cmp - won
comm -23 legal won >missing
printf '%s\n' "$root"{e3e4,h3h4,h3h5,h3h6,h3h7} |cmp - missing
for i in {0..3};do
    comm -23 "legal$i" won >"missing$i"
    printf '%s ' "$((i+4))"
    awk '{print substr($1,length($1)-3)}' "missing$i" |xargs
done
if [[ -e "$d/sign.tsv" ]];then cmp sign "$d/sign.tsv";fi
touch VERIFIED
