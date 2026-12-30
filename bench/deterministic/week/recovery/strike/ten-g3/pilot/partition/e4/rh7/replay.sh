#!/usr/bin/env bash
# Verify the entire move-30 inventory without the discovery engine.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || exit 2
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
k=$(cut -f1 "$d/../kc7/eighth.tsv")
[[ $k == *f7g6e3e4g5g4g1e2g4h3b8c7g6g7 ]]
root=${k%g1e2g4h3b8c7g6g7}
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
test "$(wc -l <legal)" == 27
for i in {0..3};do
    a=$d/rank$i
    awk -v r="$i" '(NR-1)%4==r' legal |cmp - <(cut -f1 "$a/scores.tsv")
    awk '$5==1{print $1}' "$a/scores.tsv" >>claimed
    zstd -qdc "$a/trees.zst" >>trees
done
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
awk 'NF!=3||$2!=1||seen[$1]++{exit 1}{print $1}END{if(NR!=23)exit 1}' sign |sort >won
sort claimed |cmp - won
comm -23 legal won >open
printf '%s\n' "$root"{g1e2,h3h5,h3h6,h3h7} |cmp - open
# Check every legal White reply to the two moves in the short stalemate line.
key=${root}g1f3g4f3
for reply in h3f3 f3f6;do
    echo "$key" |"$w/check" --positions |"$w/expand" |cut -f1 |cmp - <(echo "$key$reply")
    key=${key}${reply}
    if [[ $reply == h3f3 ]];then key=${key}g6f6;fi
done
if [[ -f $d/sign.tsv ]];then cmp "$d/sign.tsv" sign;fi
echo "23/27"
touch VERIFIED
