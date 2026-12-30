#!/usr/bin/env bash
# Regenerate the nineteen rejected moves and the extra king recapture.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: discover.sh D5_SPLIT NEW_DIR' >&2;exit 2; }
export LC_ALL=C WDL_PIECES=0
unset D5_NO_SHARE
here=$(cd "$(dirname "$0")"&&pwd)
split=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(bash "$here/start.sh")
k=${root}d2c2h6c1c2c1g3g2
run(){
    local tag=$1 key=$2 slots=$3 scale=${4:-4} depth=${5:-1} side=${6:-black}
    "$split" "$key" "$side" "$slots" 14 "$scale" "$depth" "$tag.gaps" >"$tag.tree" 2>"$tag.log"
}
first(){ run first "$root" 126000000; }
king(){
    run rh1 "${root}h4h1" 99300000
    run rh2 "${root}h4h2" 62000000
    run rook "${root}d2d1h6c1a1c1" 32800000 4 1 white
    run g2 "$k" 95000000
    for m in a2a3 c1b1 h4h1;do run "$m" "$k$m" 18500000;done
    for m in h4a4 h4h3;do run "$m" "$k$m" 119000000;done
}
last(){ run c1d1 "${k}c1d1" 171000000 0 3; }
rook(){
    local x=${root}h4f4h6f4
    run rf4 "$x" 91300000 0
    run h6 "${x}h5h6" 94100000 0
    run kxc1g2 "${x}d2c2f4c1c2c1g3g2" 21200000 4 3
}
if [[ ${PARALLEL:-0} == 1 ]];then
    jobs=()
    for f in first king last rook;do "$f" & jobs+=("$!");done
    failed=0
    for pid in "${jobs[@]}";do wait "$pid" || failed=1;done
    [[ $failed == 0 ]]
else
    first
    king
    last
    rook
fi
cat rf4.tree h6.tree kxc1g2.tree >later
zstd -dc "$here/rf4.zst"|cmp - later
cat g2.tree a2a3.tree c1b1.tree h4h1.tree h4a4.tree h4h3.tree c1d1.tree >king.tree
# Only the moved histories will share the proposed subtree. Reverify both.
key=$(bash "$here/../a3/start.sh")
root=${key%g3g2}f8h6
k=${root}d2c2h6c1c2c1g3g2
r=${root}d2d1h6c1a1c1
awk -F '\t' -v k="$k" -v r="$r" -v p="$root" '
    function child(m,t){return "{\"move\":\"" m "\",\"proof\":" t "}"}
    function node(win,t){return "{\"outcome\":\"" (win?"win":"loss") "\",\"children\":[" t "]}"}
    $1==r{rook=$2;next}
    {
        if(index($1,k)!=1||length($1)!=length(k)+4||seen[$1]++)exit 1
        responses=responses (n++?",":"") child(substr($1,length(k)+1),$2)
    }
    END{
        if(n!=19||!rook)exit 1
        king=node(1,child("g3g2",node(0,responses)))
        print p "d2c2h6c1c2c1\t" king >"kxc1.tree"
        both=node(0,child("a1c1",rook) "," child("d1c1",king))
        print p "d2d1\t" node(1,child("h6c1",both)) >"kd1.tree"
    }
' rook.tree king.tree
cat first.tree rh1.tree rh2.tree kd1.tree kxc1.tree >new
zstd -dc "$here/proofs.zst"|cmp - new
