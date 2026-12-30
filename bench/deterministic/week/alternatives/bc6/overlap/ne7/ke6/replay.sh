#!/usr/bin/env bash
# Recheck every dependency and replay the merged win for White.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3"; cd "$3"
k=$(cat "$d/../root")c4f7e8f7h3g1f7e6
echo "${k}c3c4" | "$w/check" --positions | "$w/expand" |cut -f1 |sort >legal
[[ $(wc -l <legal) == 18 ]]
zstd -qdc "$d/../trees.zst" |grep "^${k}c3c4" >trees
"$w/check" <trees >checked
"$w/bits" <trees |cmp - checked
awk '$2!=1{exit 1}END{if(NR!=16)exit 1}' checked
mkdir cuts
zstd -qdc "$d/../1.dag.zst" >cuts/1.dag
zstd -qdc "$d/proof.zst" >cuts/2.dag
{ head -1 "$d/../dags.tsv";cat "$d/verify.tsv"; } >expected
cut -f1,2 expected >cuts/manifest
cut -f1 checked expected |sort |cmp - legal
check(){
    for t in verify verifybits;do
        /usr/bin/time -o "$1/$t.time" -f '%e %M %x' "$v/$t" "$1" <"$1/manifest" >"$1/$t.tsv"
    done
    cmp "$1/verify.tsv" "$1/verifybits.tsv"
    cut -f1,2 "$1/verify.tsv" |cmp - "$1/manifest"
}
check cuts
cmp cuts/verify.tsv expected
"$v/join" "$k" /dev/null trees merged cuts/manifest cuts >gaps
test ! -s gaps
printf '%s\t1\n' "$k" >merged/manifest
check merged
[[ $(head -1 merged/1.dag) == c3c4 ]]
cat merged/verify.tsv
touch VERIFIED
