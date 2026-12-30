#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER JOIN_MATERIAL JOIN_REOPEN JOIN_SKIP JOIN_LOG_SKIP WDL WDL_PIECES
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
bin=$(realpath "$1")
mkdir "$2"
cd "$2"
root=xc2c4b8c6d1b3b7b5b3b5
prefix=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5
qa=xc2c4b8c6d1a4b7b5a4b5
cp "$d/../keys" keys
sed "s/^$root/$prefix/" keys >qc2
sed "s/^$root/$qa/" keys >qa4
check(){
    "$bin/check" <"$1" >"$1.sign"
    "$bin/bits" <"$1" | cmp - "$1.sign"
}
for list in qc2 keys qa4;do
    "$bin/check" --positions <"$list" >"$list.fen"
    "$bin/edges" <"$list" >"$list.edges"
done
cut -f2- keys.fen | cmp - <(cut -f2- qa4.fen)
sed -e 's@/p1p1p1pp/@/p1p1pppp/@' -e 's/ 0 9$/ 0 8/' qc2.fen |cut -f2- | cmp - <(cut -f2- keys.fen)
for file in queen8 scoopfollow stitched19;do
    zstd -qdc "$week/recovery/data/$file/trees.zst"
done |awk -v p="${prefix}c6b4b5d7d8d7" 'index($1,p)==1&&!seen[$1]++' >raw
check raw
"${CXX:-c++}" -O3 -std=c++23 -I"$week/../../.." "$d/cross.cpp" -o cross
./cross qc2 keys scan <raw >lift
check lift
cmp lift.sign "$d/lift.sign"
awk '{print $1,$4}' scan |sort |uniq -c >counts
cmp counts "$d/counts"
# Compare the full sets of legal two-ply continuations.
for who in keys qc2; do
    awk 'NR==FNR{a[$1]=NR;next}
        {parent=substr($1,1,length($1)-8); if(!(parent in a))exit 1
         print a[parent], substr($1,length($1)-7)}' "$who" "$who.edges" |sort >"$who.two"
done
comm -12 keys.two qc2.two >common
comm -23 keys.two qc2.two >only.targets
comm -13 keys.two qc2.two >only.sources
# Reconstruct the winning Black trees found by the earlier two-ply screen.
for rank in 0 1 2 3;do
    zstd -qdc "$d/../race/deeper/$rank/"{proofs,gpu}.zst
done |awk '!seen[$1]++' >base
check base
awk '$2==1{print $1}' base.sign >black
awk 'NR==FNR{b[$1]=1;next} $1 in b' black base >base.black
test "$(wc -l <black)" = 741
# The other move order in the Qa4 archive is an exact board match after c5.
t="$week/alternatives/qa4"
from=$(head -n1 "$t/joins.txt")
for name in keys qa4;do
    k=$(tail -n1 "$name")
    m=${k}g8h6
    target=${m}c4c5
    tag=$name.9
    printf '%s\n' "$from" "$target" |"$bin/check" --positions >"$tag.fen"
    test "$(cut -f2- "$tag.fen" |sort -u|wc -l)" = 1
    for color in black white;do
        gzip -dc "$t/$color.tsv.gz" | sed -n "s/^$from/$target/p" >"$tag.$color"
        check "$tag.$color"
        count=42
        [[ $color == black ]] || count=13
        awk -v n="$count" '$2!=1{exit 1} END{if(NR!=n)exit 1}' "$tag.$color.sign"
        sed -n "s/^$from/$target/p" "$t/$color.sign" |cmp - "$tag.$color.sign"
    done
    sed -n "s/^$from/$target/p" "$t/open.txt" >"$tag.open"
    test "$(wc -l <"$tag.open")" = 3
    b=$(tail -n1 keys)
    sed -n "s/^${b}g8h6/$m/p" base.black >"$tag.siblings"
    test "$(wc -l <"$tag.siblings")" = 18
    cat "$tag.siblings" "$tag.black" >"$tag.combined"
    check "$tag.combined"
    JOIN_SELECT=1 "$bin/join" "$k" "$tag.open" "$tag.combined" "$tag.plan" >"$tag.report"
    test ! -e "$tag.plan/1.dag"
    awk '$2!="missing"{exit 1}{print $1}' "$tag.report" |sort >"$tag.left"
    sort "$tag.open" | cmp - "$tag.left"
done
wc -l common only.targets only.sources
cat counts
echo 'Both histories verified. Three histories remain open in each 8.gxh3 plan.'
# Audit later White counterexamples at the three remaining lines.
zstd -qdc "$d/counters.zst" >counters
for name in keys qa4; do
    prefix9=$(tail -n1 "$name")g8h6c4c5
    s=$name.counters
    if [[ $name == qa4 ]]; then
        sed "s/^$root/$qa/" counters >"$s"
    else
        cp counters "$s"
    fi
    check "$s"
    awk -v p="$prefix9" '$2!=1||index($1,p)!=1{exit 1}' "$s.sign"
    stem=${prefix9}h6g4h3g4f7f5g4f5g7g6f5g6h7g6
    : >"$s.decisions"
    for u in d2c2 d2c3; do
        k=${stem}${u}h8h2h1h2
        printf '%s\n' "$k" "${k}g6g5c1g5" "${k}f8h6c1h6" >>"$s.decisions"
    done
    echo "${stem}g1f3h8h2f3h2" >>"$s.decisions"
    "$bin/check" --positions <"$s.decisions" |"$bin/expand" |cut -f1 |sort >"$s.legal"
    awk 'NR==FNR{win[$1]=1;next}
      {p=substr($1,1,length($1)-4); n[p]++
       if($1 in win){w[p]++;delete win[$1]}
       else m[p]=m[p]" "substr($1,length($1)-3)}
      END{if(length(win))exit 1;for(k in n)print substr(k,98),n[k],w[k]+0,m[k]}' \
        "$s.sign" "$s.legal" |sort >"$s.coverage"
    cmp "$s.coverage" "$d/coverage"
done
cmp keys.counters.sign "$d/counters.sign"
cat keys.counters.coverage

# The same board occurs in the 4...Bxd7 move order. A two-square
# pawn offer replaces an ordinary capture by compulsory en passant.
other=$(sed "s/^$qa/$root/" <<<"$from")
first=$(tail -n1 keys)g8h6c4c5
printf '%s\n' "$first" "$(tail -n1 qa4)g8h6c4c5" "$from" "$other" >moves9
"$bin/check" --positions <moves9 >moves9.fen
test "$(cut -f2- moves9.fen |sort -u|wc -l)" = 1
: >moves12
n=0
while read -r k;do
    for pawn in g7g6 g7g5;do
        n=$((n+1))
        p=${k}h6g4h3g4f7f5g4f5$pawn
        echo "${p}f5g6h7g6" >>moves12
        echo "$p" |"$bin/check" --positions |"$bin/expand" |cut -f1 >offered
        echo "${p}f5g6" |cmp - offered
        echo "${p}f5g6" |"$bin/check" --positions |"$bin/expand" |cut -f1 >taken
        echo "${p}f5g6h7g6" |cmp - taken
        rewrite_path(){
            sed -e "s/^$first/$k/" -e "s/f7f5g4f5g7g6f5g6/f7f5g4f5${pawn}f5g6/" "$1"
        }
        rewrite_path keys.9.black >"path$n"
        rewrite_path keys.9.open >"path$n.open"
        check "path$n"
        JOIN_SELECT=1 "$bin/join" "$k" "path$n.open" "path$n" "path$n.dir" >"path$n.report"
        test ! -e "path$n.dir/1.dag"
        awk '$2!="missing"{exit 1}{print $1}' "path$n.report" |sort >"path$n.left"
        sort "path$n.open" |cmp - "path$n.left"
        rewrite_path counters >"path$n.counters"
        check "path$n.counters"
        rewrite_path keys.counters.sign |cmp - "path$n.counters.sign"
    done
done <moves9
test "$n" = 8
"$bin/check" --positions <moves12 >moves12.fen
test "$(cut -f2- moves12.fen |sort -u|wc -l)" = 1
echo 'Eight full-history replays agree through the remaining three gaps.'
