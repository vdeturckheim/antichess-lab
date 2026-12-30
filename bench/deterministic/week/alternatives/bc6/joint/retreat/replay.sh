#!/usr/bin/env bash
# Replay actual trees under both orders, including the incoming moves.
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
anchor=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7b1a3
only "$anchor" c7h2
only "${anchor}c7h2" h1h2
base=${anchor}c7h2h1h2
cover "$base" 15 b7b5 d7d5
k=${base}d7d5
only "$k" h2h7 c4d5
cover "${k}h2h7" 2 h8h7
only "${k}h2h7h8h7" c4d5
cover "${k}h2h7h8h7c4d5" 25 c5c4 b7b5 h7h3 c8h3
cover "${k}c4d5" 20 c5c4 b7b5 c8h3
cover "${k}c4d5c5c4" 4 h2h7
only "${k}c4d5c5c4h2h7" h8h7
a=${k}h2h7h8h7c4d5c5c4
b=${k}c4d5c5c4h2h7h8h7
for p in "$a" "$b";do
    cover "$p" 3 c3c4
    q=${p}c3c4
    cover "$q" 24 b7b5 c8e6 e8d7 c8h3 h7h3
    for s in h7h3 c8h3;do
        other=h7h3
        [[ $s != h7h3 ]] || other=c8h3
        cover "$q$s" 2 g1h3
        only "$q${s}g1h3" "$other"
        only "$q${s}g1h3$other" g2h3
        r=$q${s}g1h3${other}g2h3
        cover "$r" 12 b7b6 b7b5 f7f6 f7f5 g7g6 g7g5 e8d8 e8d7 g8h6
        t=${r}e8d8
        cover "$t" 18 a3b1 a3c2 d5d6
        only "${t}d5d6" e7d6
        cover "${t}d5d6e7d6" 18 f1e2 f1d3 f2f3 f2f4 e3e4 h3h4 c4c5 c4b5 c4b4
        for m in a3b1 a3c2;do
            n=18;ret=b1a3
            if [[ $m == a3c2 ]];then n=20;ret=c2a3;fi
            u=$t${m}g8h6
            cover "$u" "$n" h3h4 d5d6
            only "${u}d5d6" e7d6
            cover "${u}d5d6e7d6" "$n" "$ret" c4c5 c4b4 c4d3
        done
    done
done
# Transposition is a source of proposals only. Check every history.
awk -F '\t' -v a="$a" -v b="$b" '
    function emit(k){print k "\t" $2}
    function copyrow(k,r,t){
        emit(k)
        if(index(k,a)==1)emit(b substr(k,length(a)+1))
    }
    {copyrow($1)
     old=a "c3c4h7h3g1h3c8h3g2h3"
     if(index($1,old)==1)copyrow(a "c3c4c8h3g1h3h7h3g2h3" substr($1,length(old)+1))}
' source >trees
cut -f1 trees |sort |cmp - <(sort expected)
for tool in check bits;do "$w/$tool" <trees >"$tool.tsv";done
cmp check.tsv bits.tsv
cut -f1 trees |cmp - <(cut -f1 check.tsv)
awk -F '\t' 'NF!=3||$2!=1||++seen[$1]>1{bad=1} END{exit (bad||!NR)}' check.tsv
cmp check.tsv "$d/checked.tsv"
echo '11...b5 or 11...d5 only for a Black win. 14.Kxc4 open in both chosen lines.'
