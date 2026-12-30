#!/usr/bin/env bash
# Check all announced partial frontiers, including transposed histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
zstd -qdc "$d/trees.zst" >source
moves(){
    printf '%s\n' "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort
}
only(){
    local k=$1
    shift
    moves "$k" |cmp - <(for action;do echo "$k$action";done |sort)
}
cover(){
    local k=$1 count=$2
    shift 2
    moves "$k" >all
    test "$(wc -l <all)" = "$count"
    for action;do echo "$k$action";done |sort >holes
    comm -23 holes all >illegal
    test ! -s illegal
    comm -23 all holes >>expected
}
base=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7b1a3c7h2h1h2b7b5
only "$base" h2h7 a3b5 c4b5
only "${base}a3b5h7h6" h2h6
only "${base}a3b5h7h6h2h6" g7h6 g8h6 h8h6
t=${base}a3b5h7h6h2h6h8h6
cover "$t" 22 c3b4 b5d6
only "${t}c3b4" c5b4
only "${t}b5d6" h6d6 e7d6
k=${t}c3b4c5b4
n=${t}b5d6e7d6
cover "$k" 17 b5d6 c4c5 f2f3
cover "$n" 17 c3b4 c3b3 c3b2 c3c2 c3d2 f2f3
only "${k}b5d6" h6d6 e7d6
only "${n}c3b4" c5b4
a=${k}b5d6e7d6
b=${n}c3b4c5b4
for x in "$a" "$b";do cover "$x" 11 g1h3 g1e2 f2f3 e3e4;done
f=${k}f2f3d7d6
only "$f" b5d6
only "${f}b5d6" e7d6 h6d6
cover "${f}b5d6e7d6" 9 g2g4 e3e4
# These two specific choices concede White wins after ...Rxd6.
printf '%s\n' "${t}b5d6h6d6c3b4" "${f}b5d6h6d6f1d3" >negative
cat negative >>expected
awk -F '\t' -v a="$a" -v b="$b" 'NF!=2{exit 1}
    {print}
    index($1,a)==1{print b substr($0,length(a)+1)}' source >trees
for tool in check bits;do "$w/$tool" <trees >"$tool.tsv";done
cmp check.tsv bits.tsv
cut -f1 trees |cmp - <(cut -f1 check.tsv)
awk -F '\t' 'NR==FNR{neg[$1]=1;next}
   NF!=3||$2!=(neg[$1]?-1:1)||++seen[$1]>1{bad=1}
   END{exit (bad||!FNR)}' negative check.tsv
mkdir seeds
zstd -qdc "$d/moves.zst" "$d/additions.zst" |awk -F '\t' '
    NF!=2 || ++seen[$1]>1{exit 1}
    {print $1 >"keys"
     f="seeds/" NR ".dag"
     gsub(" ","\n",$2)
     print $2 >f
     close(f)}'
i=0
while read -r key;do
    ((i+=1))
    printf '%s\t1\n' "$key" >>seeds/manifest
    if [[ $key == "$a"* ]]; then printf '%s\t%s\n' "$i" "$b${key#"$a"}" >>twins;fi
done <keys
test "$(wc -l <twins)" = 3
while read -r id key;do
    ((i+=1))
    ln "seeds/$id.dag" "seeds/$i.dag"
    printf '%s\t1\n' "$key" >>seeds/manifest
done <twins
cut -f1 check.tsv seeds/manifest |sort |cmp - <(sort expected)
for tool in verify-dag verify-dag-bits;do
    "$w/$tool" seeds <seeds/manifest >"$tool.tsv"
    cut -f1,2 "$tool.tsv" |cmp - seeds/manifest
done
cmp verify-dag.tsv verify-dag-bits.tsv
cat check.tsv verify-dag.tsv |cmp - "$d/checked.tsv"
echo '14.Kb4 and 14.Nd6 remain open. Both histories reach the same 16th move.'
