#!/usr/bin/env bash
# Check both capture orders, including normal and en passant pawn captures.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
mkdir cuts
root=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7b1a3c7h2h1h2b7b5a3b5d7d5
a=${root}h2h7h8h7c4d5c8g4
b=${root}c4d5c8g4h2h7h8h7
moves(){
    printf '%s\n' "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort
}
forced(){
    moves "$1" |cmp - <(printf '%s\n' "$1$2")
}
moves "$root" |cmp - <(printf '%s\n' "${root}c4d5" "${root}h2h7")
forced "${root}h2h7h8h7" c4d5
forced "${root}c4d5c8g4" h2h7
printf '%s\n' "$a" "$b" |"$w/check" --positions >positions
awk -F '\t' '
    $2!="4kbn1/4pppr/8/1NpP4/6b1/2K1P3/5PP1/5BN1 w - - " (2-NR) " 15"{bad=1}
    END{exit (bad||NR!=2)}
' positions
zstd -qdc "$d/trees.zst" >source
n=0
add(){
    ((++n))
    printf '%s\t1\n' "$1" >>cuts/manifest
    zstd -qdc "$d/$2.zst" >"cuts/$n.dag"
}
coverage(){
    local k=$1 count=$2
    shift 2
    moves "$k" >all
    test "$(wc -l <all)" = "$count"
    for action;do echo "$k$action";done |sort >holes
    comm -23 holes all >illegal
    test ! -s illegal
    comm -23 all holes >>expected
    cat holes >>open
}
for p in "$a" "$b";do
    coverage "$p" 24 f1e2 f2f4 c3b4 b5d6
    awk -F '\t' -v src="$a" -v p="$p" '
        index($1,src)==1&&length($1)==length(src)+4{print p substr($1,length(src)+1) "\t" $2}
    ' source >>trees
    add "${p}d5d6" d5d6
    forced "${p}f1e2" g4e2
    forced "${p}f1e2g4e2" g1e2
    for pawn in e7e6 e7e5;do
        t=${p}f1e2g4e2g1e2$pawn
        forced "$t" d5e6
        forced "${t}d5e6" f7e6
        q=${t}d5e6f7e6
        coverage "$q" 23 c3b4 b5a3 b5a7 b5d6
        awk -F '\t' -v src="${a}f1e2g4e2g1e2e7e6d5e6f7e6" -v q="$q" '
            index($1,src)==1&&length($1)==length(src)+4{print q substr($1,length(src)+1) "\t" $2}
        ' source >>trees
        add "${q}b5c7" b5c7
        add "${q}b5d4" b5d4
    done
done
test "$n" = 10
for tool in check bits;do "$w/$tool" <trees >"$tool.tsv";done
cmp check.tsv bits.tsv
cut -f1 trees |cmp - <(cut -f1 check.tsv)
awk -F '\t' 'NF!=3||$2!=1||++seen[$1]>1{bad=1} END{exit (bad||NR!=106)}' check.tsv
for tool in verify-dag verify-dag-bits;do
    "$w/$tool" cuts <cuts/manifest >"$tool.tsv"
    cut -f1,2 "$tool.tsv" |cmp - cuts/manifest
done
cmp verify-dag.tsv verify-dag-bits.tsv
cmp verify-dag.tsv "$d/dag.tsv"
cut -f1 check.tsv verify-dag.tsv |sort |cmp - <(sort expected)
echo '20/24 after both capture orders. 19/23 under 15.Be2 on each of four histories.'
