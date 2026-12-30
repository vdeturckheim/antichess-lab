#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3";cd "$3"
k=$(cut -f1 "$d/../../ten4/turn2.gap")
[[ $k == *b7c8ba7a6c8a6 ]]
base=${k%a7a6c8a6}
alt=${base/c4d5e6d5e4d5/e4d5e6d5c4d5}
[[ $base != "$alt" ]]
printf '%s\n' "$base" "$alt"|"$w/check" --positions |"$w/expand" |cut -f1 >moves
for h in "$base" "$alt";do
    grep "^$h" moves|sed "s/^$h//"|sort|xargs|grep -xF 'a7a5 a7a6 c7c5 c7c6 g7g5 g7g6 h7h5 h7h6'
done
for move in c7c6 g7g6 h7h6;do
    mkdir "$move";cd "$move"
    zstd -qdc "$d/$move/white.zst" >1.dag
    ln 1.dag 2.dag
    printf '%s\t1\n' "$base$move" "$alt$move" >manifest
    "$v/verify" . <manifest >check
    "$v/verifybits" . <manifest|cmp - check
    { cat "$d/$move/sign";sed "s/^$base/$alt/" "$d/$move/sign"; } |cmp - check
    cut -f1,2 check|cmp - manifest
    cat check
    cd ..
done
