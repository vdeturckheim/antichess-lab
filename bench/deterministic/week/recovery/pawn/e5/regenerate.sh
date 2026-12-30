#!/usr/bin/env bash
# Rebuild a White certificate after 8...e5 without an opening book.
set -euo pipefail
export LC_ALL=C
unset D5_NO_SHARE BISHOP_FILTER
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$p/../../../alternatives/d5/build.sh" "$w/jobs" shared
a=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5a2a1a2e7e5

trial() {
    ./shared/split "$1" white "$2" "$3" 4 8 "$4.gaps" >"$4.tsv"
}
trial "$a" 171000000 16 top
mapfile -t keys <top.gaps
[[ ${#keys[@]} == 10 ]]
printf '%s\n' "${keys[0]}" "${keys[6]}" "${keys[7]}" >easy
"$w/survey" scratch.db 11900000 16 4 0 <easy >easy.tsv
for j in 2 3 6 10; do
    trial "${keys[j-1]}" 174000000 13 "part$j"
    [[ ! -s part$j.gaps ]]
done
# 12.Qxd7 and 12.Qxb7 transpose after taking g7. Change only the
# first move, then replay both strategies at their original histories.
for j in 2 3; do
    sed "s/^${keys[j-1]}/${keys[j+1]}/;s/\"move\":\"d7g7\"/\"move\":\"b7g7\"/" \
        "part$j.tsv" >"part$((j+2)).tsv"
done
trial "${keys[8]}" 172000000 16 part9
[[ $(wc -l <part9.gaps) == 1 ]]
trial "$(cat part9.gaps)" 166000000 13 follow
[[ ! -s follow.gaps ]]

cat top.tsv easy.tsv part*.tsv follow.tsv >input
"$w/check" <input >input.sign
"$w/bits" <input |cmp - input.sign
# Every move before these search roots has four bytes. No promotions
# occur in the prefixes used to reconstruct the intermediate parents.
awk -v a="$a" '
index($1,a)!=1 || (length($1)-length(a))%4 {exit 1}
{ k=$1; while(length(k)>length(a)){k=substr(k,1,length(k)-4); print k} }
' input |sort -u >parents
"$w/combine" parents input >combined
"$w/check" <combined >combined.sign
"$w/bits" <combined |cmp - combined.sign
awk -v a="$a" '$1==a && $2==1 {print; n++} END{exit n!=1}' combined.sign
awk -v a="$a" '$1==a' combined >white.tsv
gzip -n -9 -c white.tsv >white.tsv.gz
gzip -dc "$p/../later/e5.gz" |cmp - white.tsv
