#!/usr/bin/env bash
# Reassemble full legal coverage after 18.Kb4 from small terminal proofs.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
bash "$d/../replay.sh" "$w" prior
mkdir seeds
zstd -qdc "$d/trees.zst" >trees
zstd -qdc "$d/moves.zst" |awk -F '\t' '
    NF!=2||++seen[$1]>1{exit 1}
    {print $1 "\t1" >>"seeds/manifest"
     f="seeds/" NR ".dag"
     gsub(" ","\n",$2)
     print $2 >f
     close(f)}
    END{if(NR!=23)exit 1}'
for tool in check bits;do "$w/$tool" <trees >"$tool.tree";done
cmp check.tree bits.tree
cut -f1 trees |cmp - <(cut -f1 check.tree)
awk -F '\t' 'NF!=3||$2!=1||++seen[$1]>1{bad=1} END{exit (bad||NR!=15)}' check.tree
verify(){
    local a=$1
    for tool in verify-dag verify-dag-bits;do
        "$w/$tool" "$a" <"$a/manifest" >"$a/$tool.tsv"
        cut -f1,2 "$a/$tool.tsv" |cmp - "$a/manifest"
    done
    cmp "$a/verify-dag.tsv" "$a/verify-dag-bits.tsv"
}
verify seeds
cmp seeds/verify-dag.tsv "$d/seeds.tsv"
base=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7b1a3c7h2h1h2b7b5a3b5d7d5
for order in h2h7h8h7c4d5c8g4 c4d5c8g4h2h7h8h7;do
    for pawn in e7e6 e7e5;do
        echo "${base}${order}f1e2g4e2g1e2${pawn}d5e6f7e6c3b4"
    done
done >roots
grep 'f7e6c3b4$' prior/open |sort |cmp - <(sort roots)
"$w/check" --positions <roots >positions
awk -F '\t' '$2!="4kbn1/6pr/4p3/1Np5/1K6/4P3/4NPP1/8 b - - 1 18"{bad=1} END{exit (bad||NR!=4)}' positions
root=$(head -n1 roots)
"$w/expand" <positions |cut -f1 |cmp - <(sed 's/$/c5b4/' roots)
echo "${root}c5b4" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >expected
test "$(wc -l <expected)" = 17
cut -f1 seeds/manifest trees |awk -v p="${root}c5b4" '
    index($1,p)!=1{exit 1}
    {print substr($1,1,length(p)+4)}' |sort -u |cmp - expected
"$w/join" "$root" /dev/null trees assembled seeds/manifest seeds >gaps
[[ ! -s gaps && -s assembled/1.dag ]]
for i in 2 3 4;do ln assembled/1.dag "assembled/$i.dag";done
awk '{print $1 "\t1"}' roots >assembled/manifest
verify assembled
cmp assembled/verify-dag.tsv "$d/verified.tsv"
comm -23 <(sort prior/open) <(sort roots) >open
echo '18.Kb4 verified on four histories. 20/23 White moves covered per history.'
