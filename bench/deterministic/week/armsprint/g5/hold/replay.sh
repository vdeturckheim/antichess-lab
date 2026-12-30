#!/usr/bin/env bash
# A hold is a guarantee that White cannot force a win. Never emit a WDL
# sign for this part of the strategy. The separate side trees have signs.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$d/../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
expand(){ "$w/check" --positions |"$w/expand" |cut -f1 |sort; }
both(){
    "$w/check" <"$1" >"$1.tsv"
    "$w/bits" <"$1" |cmp - "$1.tsv"
    awk 'NF!=3||seen[$1]++{exit 1}' "$1.tsv"
}

k=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6g8h6g2g4h6g4d1c2g4f2c2h7h8h7e1f2h7h2h1h2g7g5h2h4g5h4f1h3
l=${k}c8h3g1h3
b=${l}d8b8
b3=${b}b2b3b8b3
b4=${b}b2b4b8b4
kg=${b}f2g3h4g3
ng=${b}h3g5b8b2
for forced in "${k%????}" "${k}c8h3" "$l" "$b3" "$b4" "$ng";do
    echo "${forced%????}" |expand |cmp - <(echo "$forced")
done
echo "$ng" |expand |cmp - <(printf '%s\n' "${ng}c1b2" "${ng}g5f7")

zstd -qdc "$d/rows.zst" >rows
both rows
cmp rows.tsv "$d/rows.tsv"
awk '$2!=1{exit 1}END{if(NR!=83)exit 1}' rows.tsv
printf '%s\n' "$kg" "${b}f2g3" >parents
"$w/combine" parents rows >merged
both merged
awk -v k="$kg" -v p="${b}f2g3" '
    $1==k&&$2==-1&&$3==17420{c++}
    $1==p&&$2==1&&$3==17421{c++}
    END{if(NR!=2||c!=2)exit 1}' merged.tsv
# Exact histories keep levels separate. Count the merged 13.Kg3 only
# when evaluating 12...Qb8.
printf '%s\n' "$l" "$b" "$b3" "$b4" "$kg" |expand >legal
{ cut -f1 rows.tsv;echo "${b}f2g3"; } |sort >covered
printf '%s\n' "${l}d8d7" "${l}d8b8" "${l}f7f6" \
    "${b}b2b3" "${b}b2b4" "${b}h3g5" "${b3}a1a2" "${b3}h3g5" "${b4}h3g5" |sort >missing
cat covered missing |sort |cmp - legal
for r in "$l" "$b" "$b3" "$b4" "$kg";do
    echo "$r" |expand >current
    printf '%s\t%s/%s\n' "$r" "$(comm -12 current covered |wc -l)" "$(wc -l <current)"
done

# Derive the trusted set only after verifying the exact signed subtrees.
cp "$d/cuts" cuts
both cuts
cmp cuts.tsv "$d/cuts.tsv"
awk '$2!=1{exit 1}END{if(NR!=5)exit 1}' cuts.tsv
cut -f1 cuts.tsv >known
for mode in squares bits;do
    flags=()
    if [[ $mode == bits ]];then flags=(-DUSE_BITS);fi
    "${CXX:-g++}" -std=c++23 -O3 -I"$repo" "${flags[@]}" "$d/hold.cpp" -o "$mode"
    "./$mode" <known >"$mode.tsv"
    cmp "$mode.tsv" "$d/endpoints.tsv"
done
cmp squares.tsv bits.tsv
echo 'Black can prevent a White win after 14.Bxb2'
touch VERIFIED
