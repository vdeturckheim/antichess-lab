#!/usr/bin/env bash
# Recheck the two Black DAGs and the selected branches of the other king moves.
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
t=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7b1a3c7h2h1h2b7b5a3b5h7h6h2h6h8h6b5d6e7d6
moves "$t" >legal
test "$(wc -l <legal)" = 17
printf '%s\n' "${t}f2f3" "${t}c3b3" >roots
for k in c3b2 c3c2 c3d2;do
    x=$t$k
    printf '%s\n' "${x}c8a6g1e2" >>negative
    only "${x}h6h3" g1h3 g2h3
    echo "${x}h6h3g1h3" >>expected
done
cat negative >>expected
cover "${t}c3b2e8d8" 18 g1e2 b2a3
cover "${t}c3c2e8d8" 18 g1e2 e3e4
cover "${t}c3d2e8d8" 17 g1e2 d2e2 e3e4
cut -f1 source |sort |cmp - <(sort expected)
for tool in check bits;do "$w/$tool" <source >"$tool.tsv";done
cmp check.tsv bits.tsv
cut -f1 source |cmp - <(cut -f1 check.tsv)
awk -F '\t' 'NR==FNR{neg[$1]=1;next}
    NF!=3||$2!=(neg[$1]?-1:1)||++seen[$1]>1{bad=1}
    END{exit (bad||FNR!=52)}' negative check.tsv
mkdir seeds
zstd -qdc "$d/moves.zst" |awk -F '\t' '
    NF!=2 || ++seen[$1]>1{exit 1}
    {print $1 "\t1" >"seeds/manifest"
     f="seeds/" NR ".dag"
     gsub(" ","\n",$2)
     print $2 >f
     close(f)}'
cut -f1 seeds/manifest |cmp - roots
for i in 1 2;do test "$(head -n1 "seeds/$i.dag")" = c8a6;done
for tool in verify-dag verify-dag-bits;do
    "$w/$tool" seeds <seeds/manifest >"$tool.tsv"
    cut -f1,2 "$tool.tsv" |cmp - seeds/manifest
done
cmp verify-dag.tsv verify-dag-bits.tsv
cat check.tsv verify-dag.tsv |cmp - "$d/checked.tsv"
echo '15.f3 and 15.Kb3 lose to Ba6. After 15.Kb2, Kc2 or Kd2, Ba6 loses to 16.Ne2.'
