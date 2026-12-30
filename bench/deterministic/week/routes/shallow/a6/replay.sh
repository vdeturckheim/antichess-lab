#!/usr/bin/env bash
# Rebuild both move orders from the unresolved third-move strategy.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
x=xc2c4b7b5c4b5d7d6d1a4
a=${x}b8a6a4a6c8a6b5a6d8b8b2b3b8b3a2b3
b=${x}c8a6a4a6b8a6b5a6d8b8b2b3b8b3a2b3
for root in "$a" "$b";do grep -Fxq "${root}e8d7b1a3" "$d/../six/remaining";done
moves(){ echo "$1" |"$w/check" --positions|"$w/expand"|cut -f1|cut -c54-|sort; }
moves "$a" >seven
moves "${a}e8d7b1a3" >eight
moves "${a}e8d7b1a3d7c6" >nine
for side in white black;do
    mkdir "$side"
    i=0
    for f in "$d/$side"/*.zst;do
        name=${f##*/}
        key=${name%.zst}
        if [[ $side == white ]];then
            grep -Fxq "$key" seven eight
        else
            grep -Fxq "$key" nine
        fi
        echo "$key" >>"$side.keys"
        zstd -dqc "$f" >stream
        for root in "$a" "$b";do
            ((++i))
            ln stream "$side/$i.dag"
            printf '%s\t1\n' "$root$key" >>"$side.input"
        done
        rm stream
    done
    if [[ $side == white ]];then arr=$v/verify;bits=$v/verifybits;else arr=$w/verify-dag;bits=$w/verify-dag-bits;fi
    "$arr" "$side" <"$side.input" >"$side.sign" &
    pid=$!
    "$bits" "$side" <"$side.input" >"$side.bits"
    wait "$pid"
    cmp "$side.sign" "$side.bits"
    cut -f1 "$side.input"|cmp - <(cut -f1 "$side.sign")
    awk 'NF!=6 || $2!=1 || seen[$1]++ {exit 1}' "$side.sign"
    cmp "$side.sign" "$d/$side.sign"
done
for tag in seven eight nine;do
    side=white
    [[ $tag != nine ]] || side=black
    comm -23 "$tag" "$side.keys" >"$tag.left"
    printf '%s %s remaining of %s\n' "$tag" "$(wc -l <"$tag.left")" "$(wc -l <"$tag")"
done
