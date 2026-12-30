#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3"; cd "$3"
g=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2b7b5c4b5c8a6b5a6c7c5d2c3e7e5b1a3d8g5g2g3g5e3f2e3
e=${g}e8e7
a=${e}g1h3
b=${a}c5c4f1c4
c=${b}e7e6c4e6
f=${c}f8a3e6f7
h=${f}a3c1h1c1
shared=${g}d7d6g1h3c5c4f1c4e8e7
other=${b}d7d6
printf '%s\n' "$shared" "$other" | "$w/check" --positions >clock
cut -f2 clock | cut -d' ' -f1-4 |uniq >same
[[ $(wc -l <same) == 1 ]]
rows=("$a" "$b" "$c" "$f" "$h")
n=15
for k in "${rows[@]}";do
    echo "$k" | "$w/check" --positions | "$w/expand" |cut -f1 |sort >"$n.children"
    cut -f1 "$d/l$n.scores"|sort|cmp - "$n.children"
    zstd -qdc "$d/l$n.trees.zst" >"$n.trees"
    awk '$5==1{print $1}' "$d/l$n.scores"|sort|cmp - <(cut -f1 "$n.trees" |sort)
    cat "$n.children" >>children
    cat "$n.trees" >>trees
    ((++n))
done
"$w/check" <trees >checked
"$w/bits" <trees|cmp - checked
awk '$2!=1{exit 1}END{if(NR!=46)exit 1}' checked
mkdir cuts
i=0
for s in "$d"/*.sign;do
    ((++i))
    zstd -qdc "${s%.sign}.zst" >"cuts/$i.dag"
    cat "$s" >>original
done
sed "s/^$shared/$other/" original >expected
cut -f1,2 expected >cuts/manifest
# 63 Black replies. Four lead to a deeper White choice.
{ cut -f1 checked expected;printf '%s\n' "${b%????}" "${c%????}" "${f%????}" "${h%????}"; }|sort|cmp - <(sort children)
awk '$2!=1{exit 1}END{if(NR!=13)exit 1}' original

# A single join is sufficient. Earlier candidates all have independent
# replays. To check the source files separately use check-cuts.sh.
"$v/join" "$e" /dev/null trees merged cuts/manifest cuts >gaps
test ! -s gaps
printf '%s\t1\n' "$e" >merged/manifest
for t in verify verifybits;do
    /usr/bin/time -o "$t.time" -f '%e %M %x' "$v/$t" merged <merged/manifest >"merged/$t.tsv"
done
cmp merged/verify.tsv merged/verifybits.tsv
cut -f1,2 merged/verify.tsv|cmp - merged/manifest
cmp merged/verify.tsv "$d/first.tsv"
cat merged/verify.tsv
touch VERIFIED
