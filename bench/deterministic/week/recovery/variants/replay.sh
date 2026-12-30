#!/usr/bin/env bash
# Fresh databases only. No GPU or search jobs required.
set -euo pipefail
export LC_ALL=C REPAIR_EXPORT=1
unset NOMINATIONS PRIOR_GRAPH
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
t=$PWD
check(){
    if [[ ! -s $1 ]];then : >"$1.signs";return;fi
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
: >all
for rank in 0 1 2 3;do
    d=$p/data/$rank
    mkdir "$rank"
    cd "$rank"
    zstd -qdc "$d/hits.zst" >children
    check children
    awk '$2!=-1{exit 1}' children.signs
    sed -E 's/[a-h][1-8][a-h][1-8][nbrqk]?$//' < <(cut -f1 children) |sort -u >parents
    "$w/combine" parents children >results
    check results
    awk '$2!=1{exit 1}{print $1}' results.signs |cmp - parents
    awk -v r="$rank" 'FILENAME==ARGV[1]{s[$1];next}
        NF!=5||$1!=r||$4!=1||!($3 in s)||seen[$2,$3]++{exit 1}' results.signs "$d/install.tsv"
    cat results >>../all
    # A frozen real scout transaction with the rest of the book empty.
    zstd -qdc "$d/gpu.zst" >gpu
    check gpu
    "$w/book" fixture.db add <gpu
    read -r key side _ <"$d/report"
    mkdir before after
    zstd -qdc "$d/graph.zst" >before/graph
    cp before/graph after/
    cp "$d/variants" after/
    for phase in before after;do
        PRIOR_GRAPH="$PWD/$phase/graph" "$w/repair" fixture.db "$key" "$side" 0 1 16 1 "$phase/out"
        check "$phase/out/internal.tsv"
        check "$phase/out/win.tsv"
        awk -v n="$rank" -v q="$phase" 'BEGIN{OFS="\t"}{print n,q,$3,$4,$6,$7,$8}' \
            "$phase/out/report" >>../comparison.tsv
    done
    awk 'FILENAME==ARGV[1]{prev[$1];next}!($1 in prev){print $1}' before/out/graph after/out/graph |sort >introduced
    awk 'FILENAME==ARGV[1]{if($2==-1) ok[$1];next} $1 in ok{print $1}' gpu.signs after/variants |sort -u >wins
    test -s wins
    test -z "$(comm -23 wins introduced)"
    bash "$p/test.sh" "$w" test children
    cd "$t"
done
sort -k1,1 -k2,2 all |awk '!seen[$1]++' >distinct
check distinct
cat "$p"/data/*/install.tsv |cut -f3|sort -u >installed
"$w/check" --positions <installed |awk '{print $2,$3,$4,$5}' |sort -u >boards
cmp comparison.tsv "$p/comparison.tsv"
test "$(wc -l <distinct)" == 853
test "$(wc -l <installed)" == 672
test "$(wc -l <boards)" == 654
awk 'NF!=10 || $10!=0 || $7>$6{exit 1}
     {n+=$6;m+=$7} END{if(NR!=63 || n!=1363 || m!=53)exit 1}' "$p"/data/*/live.tsv
cat comparison.tsv
wc -l all distinct installed boards
