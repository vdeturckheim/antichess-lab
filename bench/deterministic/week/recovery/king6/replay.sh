#!/usr/bin/env bash
# The controls compare candidate selection. Only complete, dual-replayed
# strategies supply signs. Counterexamples alone never establish a root.
set -euo pipefail
umask 077
export LC_ALL=C JOIN_SELECT=1
unset JOIN_COUNTER JOIN_MATERIAL
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
cd "$out"
root=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7e8d7b1c3b4a2c3a2
k=${root}d7e6
ep=${root}e7e6
q=${ep}c4c5f8c5
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
for t in counter f4 support;do gzip -dc "$p/$t.gz" >"$t";dual "$t";done
printf '%s\t-1\t17724\n' "${k}g2g4d8d2e1d2g7g5f2f4" |cmp - f4.sign
echo "${k}g2g4d8d2e1d2g7g5" >parent
"$w/combine" parent f4 >refutation
dual refutation
printf '%s\t1\t17725\n' "$(<parent)" |cmp - refutation.sign
for m in c4c5 g2g4;do
    key=$k${m}d8d2e1d2a8b8
    printf '%s\t1\t25\n' "$key" |cmp - <(grep "^$key[[:space:]]" counter.sign)
done
checkopen(){
    "$w/join" "$k" /dev/null "$1" "$2" >"$2.gaps"
    [[ ! -e $2/1.dag && $(wc -l <"$2.gaps") == "$3" ]]
}
checkopen counter original 9
awk 'substr($1,70,4)!="a8b8"{exit 1}' original.gaps
export JOIN_COUNTER=1
checkopen counter avoiding 15
awk 'substr($1,70,4)!="g7g5"{exit 1}' avoiding.gaps
cat counter f4 >augmented
checkopen augmented current 10
cut -f1 current.gaps |cmp - "$p/final"
grep -Fxq "${k}g2g4" "$p/final"
mkdir f3
gzip -dc "$p/f3.gz" >f3/1.dag
printf '%s\t1\n' "${q}f2f3" >manifest
"$w/verify-dag" f3 <manifest >f3.sign
"$w/verify-dag-bits" f3 <manifest |cmp - f3.sign
cmp "$p/f3.sign" f3.sign
awk '$2!=1{exit 1}END{if(NR!=47)exit 1}' support.sign
for move in "$k" "$ep" "$q";do
    echo "$move" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
    comm -23 legal <(cut -f1 support.sign f3.sign |sort) >"$move.gaps"
    case $move in
        "$k") missing=(c4c5 g2g4);n=19;;
        "$ep") missing=(a2b4 c4c5);n=19;;
        "$q") missing=(b2b3 d2d4 e1d1 e2e3 g1h3 h2h4);n=18;;
    esac
    [[ $(wc -l <legal) == "$n" ]]
    printf "$move%s\n" "${missing[@]}" |sort |cmp - "$move.gaps"
done
# A solved positive control must survive the filter and both DAG verifiers.
"$w/join" "${q}f2f3" /dev/null /dev/null solved manifest f3 >none
[[ ! -s none ]]
"$w/verify-dag" solved <manifest >solved.sign
"$w/verify-dag-bits" solved <manifest |cmp - solved.sign
cmp f3.sign solved.sign
echo '17/19 for each Black candidate, 12/18 after Bxc5. Both remain open.'
