#!/usr/bin/env bash
# Reproduce derivation from graph structure plus independently replayed
# leaves. Never query a live book or depend on a search finishing in time.
set -euo pipefail
export LC_ALL=C
unset NOMINATIONS REPAIR_EXPORT PRIOR_GRAPH
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
root=xc2c4b7b5c4b5d7d6
run(){
    PRIOR_GRAPH=$1 "$w/repair" test.db "$2" black 0 1 16 4102444800 "$3"
}
verify(){
    "$w/check" <"$1" >signs
    "$w/bits" <"$1" |cmp - signs
}
# A terminal White win from test-check.sh closes two levels. Only the
# highest derived node belongs in the export. An adjacent prefix that
# repeats the d6 position must never acquire a sign.
parent=${root}a2a4d8d7b1c3d7b5c3b5d6d5b5a7a8a7e2e4d5e4f1d3e4d3d1b3a7a4b3d3a4a1d3h7a1c1h7h8c1e1h8g7f8g7d2d3g7b2g1f3e1h1f3d2h1h2f2f3h2g2f3f4g2d2d3d4b2d4
printf '%s\t0\n' "${parent}f4f5c8f5" >simple
printf '%s\t0\n' "${root}g1f3g8f6f3g1f6g8" >>simple
run simple "$root" off
[[ ! -e off/internal.tsv ]]
export REPAIR_EXPORT=1
run simple "$root" on
for file in variants graph report gaps win.tsv;do cmp "off/$file" "on/$file";done
[[ ! -s on/win.tsv ]]
verify on/internal.tsv
printf '%s\t1\t3\n' "$parent" |cmp - signs
head -1 simple >solved
run solved "$parent" hit
[[ ! -s hit/internal.tsv ]]
cmp hit/win.tsv on/internal.tsv
"$w/book" test.db add <on/internal.tsv
run simple "$root" again
[[ ! -s again/internal.tsv && ! -s again/win.tsv ]]
echo "$parent" |"$w/book" test.db probe |cmp - on/internal.tsv

# Strip one winning edge from each positive proof. Rebuilding those
# parents supplies more than 128 candidates, including a single oversized
# 3.f3 witness. The latter must not block unrelated smaller strategies.
{
    gzip -dc "$d/../../../c4root/f3.json.gz" |awk -v k="${root}f2f3" 'NF{print k "\t" $0}'
    gzip -dc "$d"/../reply/cohort/{A,B,C,D}/all.tsv.gz
} |awk -F'\t' 'index($2,"{\"outcome\":\"win\"")==1 && match($2,/"move":"[a-h][1-8][a-h][1-8][nbrqk]?"/){
    k=$1 substr($2,RSTART+8,RLENGTH-9)
    at=index($2,"\"proof\":")+8
    print k "\t" substr($2,at,length($2)-at-2)
}' >leaves
"$w/book" test.db add <leaves
cut -f1 leaves |awk '{print $1,0}' >wide
run wide "$root" capped
[[ ! -s capped/win.tsv && $(wc -c <capped/internal.tsv) -le 8388608 ]]
verify capped/internal.tsv
awk -v huge="${root}f2f3" '$1==huge{exit 1}
    {for(k in seen)if(index(k,$1)==1 || index($1,k)==1)exit 1;seen[$1]=1}
    END{if(NR!=128)exit 1}' signs
echo 'PASS intermediate replay, prefix safety, root suppression, reuse and export bounds'
