#!/usr/bin/env bash
# Recreate the six exact lists of unproved histories, regenerate all omitted
# sibling proofs and replay them independently. Optional second argument
# repeats the bounded DFPN searches with no database.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../.." && pwd)
qa=$week/alternatives/qa4
[[ $# == 1 || ( $# == 2 && $2 == --rerun ) ]] || { echo "usage: replay.sh NEW_DIRECTORY [--rerun]" >&2; exit 1; }
mkdir -- "$1"
cd "$1"
if [[ -n ${QUEENSIDE_BIN:-} ]];then
    bin=$(realpath "$QUEENSIDE_BIN")
else
    bin=$PWD/bin
    CERT_NODES=2000000 bash "$(realpath "$week/shortcut/build.sh")" "$bin"
fi
c++ -std=c++23 -O3 -I"$(realpath "$week/a4/../../../..")" "$week/a4/siblings.cpp" -o siblings
bash "$d/plans.sh"
check(){
    "$bin/check" <"$1" >"$1.sign"
    "$bin/bits" <"$1" |cmp - "$1.sign"
    awk '$2!=1{exit 1} {n+=$3} END{if(NR==0)exit 1;print FILENAME, NR, "wins,", n, "nodes"}' "$1.sign"
}
if [[ ${2:-} == --rerun ]];then
    mkdir jobs
    while read -r id key side cap profile scale depth expanded slots kept pending elapsed;do
        p=jobs/$id
        "$bin/split" "$key" "$side" "$cap" "$profile" "$scale" "$depth" "$p.gaps" >"$p.tsv" 2>"$p.log"
        cut -d, -f2-5 "$p.log" |cmp - <(echo "$expanded,$slots,$kept,$pending")
        cat "$p.tsv" >>raw
        cat "$p.log" >>fresh.csv
    done <"$d/trials.tsv"
    awk -F'\t' '!seen[$1]++' raw >pieces
    gzip -dc "$d/pieces.tsv.gz" |cmp - pieces
else
    gzip -dc "$d/pieces.tsv.gz" >pieces
fi
"$bin/check" <pieces >raw.sign
"$bin/bits" <pieces |cmp - raw.sign
bash "$d/derive.sh" "$bin"
check inherited
check derived
cmp derived.sign "$d/expected.sign"
"$bin/check" --positions <permutations |awk -F'\t' '{n[$2]++}END{
   if(length(n)!=2 || NR!=12)exit 1; for(k in n)if(n[k]!=6)exit 1}'
sort -u side >distinct.side;test "$(wc -l <distinct.side)" -eq 2; "$bin/check" --positions <distinct.side |cut -f2 |sort -u >extra.positions
test "$(wc -l <extra.positions)" -eq 1
for order in BQN BNQ QBN QNB NBQ NQB;do
    awk 'NR==FNR{a[$1]=1;next} $1 in a' "$order.want" inherited derived |sort >"$order.tsv"
    cut -f1 "$order.tsv" |cmp - "$order.want"
    echo "$order covers $(wc -l <"$order.want") siblings with $(wc -l <"$order.open") gaps"
done
# Normal capture on e6 and en passant capture on e6 reach the same board
# under two earlier move orders. Verify every prefix independently.
start=$(head -1 "$qa/joins.txt")
before=${start}h6g4h3g4f7f5g4f5
while read -r path;do
    for play in e7e5 e7e6;do
        parent=${path}h6g4h3g4f7f5g4f5$play
        echo "$parent" >>white.parents
        sed -n "s/^\(${before}e7e5f5e6\)\t/${parent}f5e6\t/p" pieces >>white.children
    done
done <"$qa/joins.txt"
"$bin/combine" white.parents white.children >white.tsv
check white.tsv
test "$(wc -l <white.tsv)" -eq 4
cut -f1 white.tsv |"$bin/check" --positions |awk '$3!="w"{exit 1}'

cmp QBN.open "$d/open.keys"
awk '$1=="xc2c4b8c6d1a4b7b5a4b5c6b4b5d7c8d7b1c3b4a2c3a2g8h6a1b1"' derived >rb1.tsv
check rb1.tsv
test "$(wc -l <rb1.tsv)" -eq 1
