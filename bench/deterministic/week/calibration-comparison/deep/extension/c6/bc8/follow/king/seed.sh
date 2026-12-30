#!/usr/bin/env bash
# Enumerate all answers to the outpost sacrifice from the two king moves.
# The four non-bishop promotion branches transpose immediately after Rxg1.
# These are only proposals, replay must cover all answers independently.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: seed.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
export LC_ALL=C
mkdir "$2"; cd "$2"
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
while read -r key;do
    rank=${key: -1}
    [[ $rank == 7 || $rank == 8 ]]
    x=${key}h3f4e5f4g2g3f4g3f8c5g3h2c5g1h2g1
    {
        kids "${x}ba1g1"|while read -r k;do
            case $k in
                *h7h6) kids "${k}h4h5"|sed 's/$/g1g5h6g5/' ;;
                *h7h5) if [[ $rank == 8 ]]; then
                    kids "${k}a2a4"|sed 's/$/g1g4h5g4/'
                else
                    echo "${k}g1g4h5g4"
                fi ;;
                *) echo "${k}g1g6h7g6" ;;
            esac
        done
        for m in k n q r;do echo "${x}${m}a1g1";done
    } |sort >"b$rank.seed"
    "$bin/check" --positions <"b$rank.seed" >"b$rank.boards"
    [[ $(wc -l <"b$rank.boards") == $((35-2*rank)) ]]
done <"$here/../shared/open"
