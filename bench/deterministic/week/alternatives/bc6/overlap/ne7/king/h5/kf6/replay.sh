#!/usr/bin/env bash
# Verify the thirteen independent streams, then test the three knight trades.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits ]]; then
    white=$(realpath "$2")/white
    bash "$d/../../../../../../../recovery/pawn/nh4/build.sh" "$w" "$white"
fi
white=$(realpath "$white")
cd "$2"
moves(){ "$w/check" --positions | "$w/expand" | cut -f1 | sort; }
verify(){
    for v in verify verifybits; do
        "$white/$v" "$1" <"$1/manifest" >"$1/$v"
        cmp "$1/$v" "$2"
    done
}
r=$(grep 'f7f6$' "$d/../open")
[[ $r == "$(cat "$d/../root")g3g4h5g4h2h3g4h3h1h3f7f6" ]]
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
mkdir dag
cut -f1,2 "$d/sign.tsv" >dag/manifest
i=0
while read -r key sign; do
    [[ $key == "$r"g1e2* && $sign == 1 ]]
    i=$((i+1))
    zstd -qdc "$d/$i.dag.zst" >"dag/$i.dag"
done <dag/manifest
[[ $i == 13 ]]
verify dag "$d/sign.tsv"
head -n7 dag/manifest >donors
sed -n '4p' "$d/sign.tsv" | cmp - "$d/demo.tsv"
moves <<<"${r}g1e2" >legal
awk -v k="${r}g1e2" 'index($1,k)==1 && $2==1 {print $1}' "$d/../sign.tsv" | sort >earlier
[[ $(wc -l <legal) == 8 && $(wc -l <earlier) == 5 ]]
comm -23 legal earlier >open
: >trades
while read -r k; do
    moves <<<"${k}e2d4" | cmp - <(echo "${k}e2d4e5d4")
    echo "${k}e2d4e5d4e3d4" >>trades
done <open
[[ $(wc -l <trades) == 3 ]]
moves <trades >roots
"$w/check" --positions <roots >boards
[[ $(wc -l <roots) == 26 && $(cut -f2 boards | sort -u | wc -l) == 17 ]]
"$white/join" --forest "$r" /dev/null /dev/null forest donors dag <roots >result
mkdir wins
i=0
j=0
while read -r key ok holes; do
    i=$((i+1))
    if [[ $ok == 1 ]]; then
        [[ $holes == 0 ]]
        j=$((j+1))
        printf '%s\t1\n' "$key" >>wins/manifest
        ln "forest/$i.dag" "wins/$j.dag"
    else
        [[ $holes -gt 0 && ! -e forest/$i.dag ]]
        echo "$key" >>remaining
    fi
done <result
[[ $i == 26 && $j == 9 ]]
verify wins "$d/transposed.tsv"
"$w/check" --positions <remaining >unknown
[[ $(cut -f2 unknown | sort -u | wc -l) == 10 ]]
awk -F'\t' 'NR==FNR{pending[$2]=1;next} ($2 in pending){exit 1}' unknown \
    <(cut -f1 wins/manifest | "$w/check" --positions)
echo 'Checked 13 certificates and 9 of 26 post-trade histories. 10 distinct boards pending.'
