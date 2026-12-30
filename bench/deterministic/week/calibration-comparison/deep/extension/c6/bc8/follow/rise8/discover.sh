#!/usr/bin/env bash
# Native finite search. These budgets only reproduce the selected runs.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: discover.sh D5_SPLIT NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
split=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$here/../rise/roots.sh" ne8 >keys
export WDL_PIECES=0 LC_ALL=C
unset D5_NO_SHARE
run(){
    local tag=$1 k=$2 slots=$3 depth=$4 side=${5:-white}
    "$split" "$k" "$side" "$slots" 14 4 "$depth" "$tag.gaps" >"$tag.tree" 2>"$tag.log"
}
bh=$(sed -n 5p keys)h1h2h6d2c1d2
e5=$(sed -n 8p keys)f3f4e5f4g2g3f4g3
run bd2 "$bh" 4500000 1
run ng5 "${bh}f7f6d2g5h7g5" 5210000 2
run g4 "${bh}f7f6d2g5f6g5g2g4" 5210000 1
for m in h1h4 d2e1 d2d1;do run "$m" "$e5$m" 38500000 1;done
zstd -dc "$here/finite.zst" >finite
cat bd2.tree ng5.tree g4.tree h1h4.tree d2e1.tree d2d1.tree|cmp - finite
run ra4 "${e5}h1h4g3g2h4a4f8h6" 109000000 3 black
run rh3 "${e5}h1h4g3g2h4h3" 109000000 3 black
zstd -dc "$here/black.zst" >black
cat ra4.tree rh3.tree|cmp - black
