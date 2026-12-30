#!/usr/bin/env bash
# Verify all other published cuts, and account for the legal moves.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3"; cd "$3"
root=$(cat "$d/../ne7/root")
k=${root%g8e7}
echo "$k" | "$w/check" --positions | "$w/expand" |cut -f1|sort >legal
base=$d
d=$d/family16
cut -f1 "$d/scout.tsv" |sort |cmp - legal
zstd -qdc "$d/gpu.zst" >trees
"$w/check" <trees >checked
"$w/bits" <trees |cmp - checked
awk '$5==1{print $1}' "$d/scout.tsv"|sort |cmp - <(cut -f1 checked|sort)
awk '$2!=1{exit 1}END{if(NR!=6)exit 1}' checked
i=0
while read -r key rest;do
    ((++i))
    [[ $key == "$k"???? ]]
    zstd -qdc "$d/${key#"$k"}.zst" >"$i.dag"
done <"$d/signs.tsv"
zstd -qdc "$base/kd8.zst" >7.dag
cat "$d/signs.tsv" "$base/kd8.tsv" >expected
cut -f1,2 expected >manifest
for t in verify verifybits;do
    /usr/bin/time -o "$t.time" -f '%e %M %x' "$v/$t" . <manifest >"$t.tsv"
    cmp "$t.tsv" expected
done
awk '$2!=1{exit 1}END{if(NR!=7)exit 1}' verify.tsv
cut -f1 checked verify.tsv |sort >won
{ cat won;printf '%s\n' "${k}g8h6" "${k}g8e7"; }|sort |cmp - legal
touch VERIFIED
