#!/usr/bin/env bash
# Rebuild the finite wins used along the 26.a3 route.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: finite.sh D5_SPLIT NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
split=$(realpath "$1")
mkdir "$2";cd "$2"
export WDL_PIECES=0 LC_ALL=C
unset D5_NO_SHARE
run(){
    local tag=$1 k=$2 slots=$3 depth=$4
    "$split" "$k" white "$slots" 14 4 "$depth" "$tag.gaps" >"$tag.tree" 2>"$tag.log"
}
a=$(bash "$here/start.sh")a2a3
b=${a}f7f5d2e3
c=${b}f5f4e3f4
run a3 "$a" 53100000 1
run e6 "${a}e7e6" 36600000 1
run kc7 "${a}c8c7" 36600000 1
run ke3 "$b" 40100000 1
run f4 "${b}f5f4" 93600000 2
run e5 "${c}e7e5" 27300000 1
zstd -dc "$here/finite.zst" >finite
cat a3.tree e6.tree kc7.tree ke3.tree f4.tree e5.tree|cmp - finite
