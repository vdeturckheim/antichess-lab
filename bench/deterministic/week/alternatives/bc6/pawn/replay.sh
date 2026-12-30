#!/usr/bin/env bash
# Verify roots and forest members without the GPU, search engine or tables.
set -euo pipefail
export LC_ALL=C JOIN_SELECT=1
[[ $# == 3 ]]
w=$(realpath "$1")
white=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
(cd "$d" && sha256sum --quiet -c SHA256SUMS)
mkdir "$3"
cd "$3"
x=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5
b=${x}d2c3b7b5c4b5
trapkey=${b}c5c4f1c4d8c7c4f7e8f7b5b6
children(){ echo "$1"|"$w/check" --positions |"$w/expand" |cut -f1|sort; }
for t in support counters;do
    zstd -qdc "$d/$t.zst" >"$t"
    "$w/check" <"$t" >"$t.sign"
    "$w/bits" <"$t"|cmp - "$t.sign"
    cut -f1 "$t" >"$t.paths"
    "$w/check" --positions <"$t.paths"|paste "$t.sign" - |
        awk -F'\t' -v t="$t" '$1!=$4 || $2!=(($5~/ w /)==(t=="support") ? 1:-1) {exit 1}
        {sum+=$3}END{if(!NR)exit 1;print t,NR,sum}'
done
children "$x" >ninth
mkdir kc1
zstd -qdc "$d/kc1.zst" >kc1/1.dag
printf '%s\t1\n' "${x}d2c1" >kc1/manifest
"$w/verify-dag" kc1 <kc1/manifest >kc1/sign
"$w/verify-dag-bits" kc1 <kc1/manifest|cmp - kc1/sign
awk 'NF!=6||$2!=1||$4!=127827{exit 1}END{if(NR!=1)exit 1}' kc1/sign
[[ $(wc -l <ninth) == 21 ]]
{ cat ninth; echo "$trapkey"; } |sort >black.keys
"$w/join" --forest "$x" counters.paths counters black kc1/manifest kc1 <black.keys >black.manifest
"$w/verify-dag" black <black.manifest >black.sign
"$w/verify-dag-bits" black <black.manifest |cmp - black.sign
awk '$2!=1{exit 1}' black.sign
cmp "$d/black.sign" black.sign
grep -q "^$trapkey[[:space:]]" black.sign
comm -23 ninth <(cut -f1 black.sign|sort) >others
cmp "$d/others.keys" others
# Require legal first choices even on unresolved routes.
"$w/check" --positions <"$d/paths" >routes
cat support.paths "$d/paths" >all.paths
: >legal
while read -r label key;do children "$key" >>legal;done <"$d/groups"
sort -u legal >targets
"$white/join" --forest "$b" all.paths support made <targets >manifest
"$white/verify" made <manifest >sign
"$white/verifybits" made <manifest|cmp - sign
cut -f1 manifest|cmp - targets
awk '$2!=1{exit 1}' sign
cmp sign "$d/white.sign"
while read -r label key;do
    awk -v t="$label" -v k="$key" 'index($1,k)==1&&length($1)==length(k)+4 {
        s+=$2;n++;if(!$2)g=g" "substr($1,length(k)+1)}
        END{if(!n)exit 1;print t,s,n,g}' manifest
done <"$d/groups" >coverage
cmp coverage "$d/coverage"
cat coverage
while read -r first second; do
    printf '%s\n' "$first" "$second" | "$w/check" --positions >pair
    [[ $(wc -l <pair) == 2 && $(cut -f2 pair|sort -u|wc -l) == 1 ]]
done <"$d/equalities"
# The board after this shared bishop sacrifice agrees but the clocks differ.
from_b5=${x%c7c5}b7b5c4b5
for step in c7c6 c7c5; do
    children "$from_b5$step" |cmp - <(echo "${from_b5}${step}b5c6")
done
printf '%s\n' "${b}c8a6b5a6" "${from_b5}c8a6b5a6c7c5d2c3" |
    "$w/check" --positions |cut -f2 >two
[[ $(cut -d' ' -f1-4 two |sort -u|wc -l) == 1 ]]
cut -d' ' -f5 two |cmp - <(printf '0\n1\n')
cat black.sign
