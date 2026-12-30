#!/usr/bin/env bash
# One line for each decision Black would need to win against.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
play(){
    "$w/expand" <position >moves
    awk -v target="$k$1" '$1==target' moves >position
    [[ $(wc -l <position) == 1 ]]
    if [[ $2 == forced ]];then [[ $(wc -l <moves) == 1 ]];fi
    k=$k$1
}
for choice in b7b5 c7c6 e7e6 c7c5 g7g6 a7a6 b8c6 g7g5;do
    k=xc2c4
    echo "$k"|"$w/check" --positions >position
    play "$choice" any
    if [[ $choice == b7b5 ]];then
        play c4b5 forced
        base=$k
        cp position anchor
        for move in e7e6 c8a6 b8a6 d7d6;do
            k=$base
            cp anchor position
            play "$move" any
            case $move in
                c8a6) play b5a6 forced;play b8a6 forced;;
                b8a6) play b5a6 forced;play c8a6 forced;;
            esac
            "$w/expand" <position
        done
    else
        "$w/expand" <position
    fi
done|sort
