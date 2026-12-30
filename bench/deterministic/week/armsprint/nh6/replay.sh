#!/usr/bin/env bash
# Decode the archived choices and verify from the initial position.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir -- "$3"
out=$(realpath "$3")
cd "$out"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$d/../census/tree.cpp" -o trees
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
# The strategy is a partial Black policy. Select the six Black
# choices in the key and require every White sibling to have a proof.
k=$(cat "$d/key")
[[ ${#k} == 69 && $k == xc2c4b7b5c4b5d7d6a2a4* ]]
for n in 21 29 37 45 53 61; do echo "${k:0:$n}";done >prefixes
"$w/edges" <prefixes >prefix.stats
awk -v k="$k" 'index(k,$2)==1 && index(k,$3)==1{print $1}' edges.tsv |cmp - prefixes
awk -v k="$k" 'index(k,$2)==1 && index(k,$3)!=1{print $3}' edges.tsv |sort >siblings
for f in route easy;do
    zstd -qdc "$d/$f.zst" |./trees decode >"$f.tsv"
    "$w/check" <"$f.tsv" >"$f.sign"
    "$w/bits" <"$f.tsv" |cmp - "$f.sign"
done
awk '$2!=1 || (length($1)-1)%8!=4{exit 1}{n+=$3;print $1}END{if(NR!=41||n!=356601)exit 1}' route.sign |sort |cmp - siblings
for f in bb7 qd7 f6;do
    mkdir "$f"
    u=$(cut -f1 "$d/$f.sign")
    printf '%s\t1\n' "$u" >"$f/manifest"
    zstd -qdc "$d/$f.zst" | ./ranks decode white "$u" >"$f/1.dag"
    for v in verify verifybits;do
        "$white/$v" "$f" <"$f/manifest" |cmp - "$d/$f.sign"
    done
done
"$w/edges" <"$d/key" >legal
cut -f2 edges.tsv |sort -u >all
[[ $(wc -l <all) == 19 ]]
cat easy.sign "$d/"*.sign |awk -v k="$k" '
    index($1,k)!=1 || $2!=1 || length($1)!=length(k)+4{exit 1}
    {print $1}
' |sort -u >won
[[ $(wc -l <won) == 12 ]]
comm -13 all won >extra
[[ ! -s extra ]]
comm -23 all won |cmp - "$d/open"
echo 'PASS 41 Black sibling wins covering six decisions, 12/19 White wins after 9.Rxh2'
