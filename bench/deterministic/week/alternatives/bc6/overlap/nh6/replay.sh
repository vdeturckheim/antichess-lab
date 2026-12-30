#!/usr/bin/env bash
# Compose the two disjoint streams. Both independent replay engines must
# consume the result exactly, starting before the compulsory bishop capture.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3";cd "$3"
k=$(cat "$d/../ne7/root")
k=${k%g8e7}g8h6
x=${k}c4f7
y=${x}h6f7h3g5
moves(){ echo "$1" | "$w/check" --positions | "$w/expand" | cut -f1 |sort; }
moves "$k" |cmp - <(echo "$x")
moves "$x" |cmp - <(printf '%s\n' "${x}e8f7" "${x}h6f7")
moves "$y" |cmp - <(echo "${y}f7g5")
[[ $(cut -f1 "$d/verify.tsv") == "${y}f7g5" ]]
[[ $(cut -f1 "$d/king.tsv") == "${x}e8f7" ]]
{ echo c4f7;zstd -qdc "$d/king.zst";echo h3g5;zstd -qdc "$d/proof.zst"; } >1.dag
printf '%s\t1\n' "$k" >manifest
for t in verify verifybits;do
    /usr/bin/time -o "$t.time" -f '%e %M %x' "$v/$t" . <manifest >"$t.tsv"
done
cmp verify.tsv verifybits.tsv
cut -f1,2 verify.tsv|cmp - manifest
cat verify.tsv
touch VERIFIED
