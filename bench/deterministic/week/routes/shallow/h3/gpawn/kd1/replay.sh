#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
mkdir dag
zstd -qdc "$d/trees.zst" >trees
for i in 1 2 3;do zstd -qdc "$d/$i.zst" >dag/$i.dag;done
cut -f1 "$d/verified" |awk '{print $0"\t1"}' >manifest
root=$(head -1 manifest |cut -c1-109)
[[ $root == *g2g4g7g5e1d1 ]]
zstd -qdc "$d/trace.zst" |awk '$6!=0{print $2"\t"$6}'|sort >expected
[[ $(wc -l <expected) == 1338 ]]
function dual {
    "$w/check" <trees >signs
    "$w/bits" <trees |cmp - signs
    cut -f1,2 signs|sort|cmp - expected
    "$w/verify-dag" dag <manifest >checked
    "$w/verify-dag-bits" dag <manifest |cmp - checked
    cmp checked reference
}
cp "$d/verified" reference
dual
# Scope the Black plan to 14...Rd8, 15...Ra8 against f3 and
# 17...d5 against Na3. Leave any missing response unresolved.
d8=${root}f8d8
a8=${d8}f2f3d8a8
forced=${a8}b1a3a8a3b2a3
d5=${forced}d6d5
awk -F'\t' -v r="$d8" -v a="$a8" -v d="$d5" '
    function edge(k){return index($1,k)==1 && length($1)==length(k)+4}
    edge(r)||edge(a)||edge(d)||index($1,a"d1c2d6d5")==1' trees >selected
printf '%s\n' "$a8" "$d5" >paths
"$w/join" "$d8" paths selected trial manifest dag >gaps
[[ ! -e trial/1.dag ]]
awk '$2!="missing"{exit 1}{print $1}' gaps |sort|cmp - <(printf '%s\n' "${d8}d1c2" "${d8}d1e1" "${d5}e2e4" |sort)
for f in manifest trees reference expected;do
    sed -i 's/c8h3h1h3a7a2a1a2/a7a2a1a2c8h3h1h3/' "$f"
done
dual
cat gaps
