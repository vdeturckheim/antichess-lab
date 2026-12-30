#!/usr/bin/env bash
# Offline verification. Optional JSON additions must cover both 21st-move
# endings. Emit the two assembled White strategies only after full replay.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
extra=
if [[ $# == 2 ]];then extra=$(realpath "$2");fi
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
check(){
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
    awk -v n="$2" -v total="$3" '$2!=1{exit 1}{m+=$3}
        END{if(NR!=n || (total && m!=total))exit 1;print NR,"wins for mover",m,"nodes"}' "$1.signs" >&2
}
# White has one compulsory capture in each of these three positions.
sed -n '1p;2p;6p' "$d/../six.tsv" >base
cut -f1 base |"$w/check" --positions |cmp - base
"$w/expand" <base >forced
[[ $(wc -l <forced) == 3 ]]
"$w/expand" <forced |cut -f1 |sort >outer
gzip -dc "$d/support.tsv.gz" >support
check support 46 115544
cut -f1 support |sort >known
comm -23 outer known |"$w/check" --positions |cmp - "$d/missing.tsv"
[[ $(wc -l <outer) == 60 && $(wc -l <"$d/missing.tsv") == 14 ]]
# 7...Na6 and 7...g5 can transpose, but neither order compels this policy.
a=xc2c4b7b5c4b5d7d6b5b6a7b6g2g4c8g4f2f3g4f3g1f3a8a2a1a2
printf '%s\n' "$a"{b8a6a2a6g7g5f3g5,g7g5f3g5b8a6a2a6} |
    "$w/check" --positions |cut -f2 |sort -u >twin
[[ $(wc -l <twin) == 1 ]]
gzip -dc "$d/refuted.tsv.gz" >refuted
check refuted 2 206
printf '%s\n' "$a"{b8a6a2a6d8a8a6a8,g7g5f3g5b8a6g5f7} |cmp - <(cut -f1 refuted.signs)
cut -f1 refuted.signs |"$w/check" --positions |awk '$3!="b"{exit 1}'
cut -f2 "$d/trials.tsv" |"$w/check" --positions >/dev/null
awk 'NF!=11||$5!=0{exit 1}{s+=$4;n+=$11} END{if(s!=627 || n!=1900778166)exit 1}' "$d/trials.tsv"

# Both queen defenses and both orders of the two forced Black captures.
c=xc2c4b7b5c4b5d7d6b5b6c7b6g2g4c8g4f2f3g4f3g1f3g7g5f3g5
tailmoves=b8c6c1c6a8d8c6b6a7b6e2e3b6b5a3b5d8b8b5d6b8b2d6f7b2d2e1d2e8f7d2c1f7g6h2h7g6h7e3e4
for sq in c7 c8;do
    key=${c}d8${sq}g5h7h8h7b1a3
    echo "${key}h7h2h1h2${sq}c1a1c1$tailmoves"
    echo "${key}${sq}c1a1c1h7h2h1h2$tailmoves"
done >paths
"$w/check" --positions <paths >last
awk '{for(i=57;i<=length($1);i+=4)print substr($1,1,i)}' paths |sort -u >parents
awk 'length($1)%8==5' parents |"$w/check" --positions |
    "$w/expand" |cut -f1 |sort >children
comm -23 children parents >required
gzip -dc "$d/queens.tsv.gz" >queens
check queens 322 18310
cut -f1 queens |sort >answered
comm -23 required answered |"$w/check" --positions |cmp - "$d/ends.tsv"
[[ $(wc -l <required) == 330 && $(wc -l <"$d/ends.tsv") == 8 ]]
cut -f2 "$d/ends.tsv" |sort |uniq -c |awk '$1!=4{exit 1} END{if(NR!=2)exit 1}'
echo 'PASS 322 checked replies, 8 unresolved histories, 2 distinct positions' >&2
[[ -n $extra ]] || exit 0
"$w/graft" "$extra" "$d/ends.tsv" >filled
check filled 8 0
cat queens filled >all
"$w/combine" parents all |awk -F'\t' 'length($1)==57' >out
check out 2 0
cat out
