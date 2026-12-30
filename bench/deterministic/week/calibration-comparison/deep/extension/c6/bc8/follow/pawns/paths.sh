#!/usr/bin/env bash
# Derive full pawn-advance histories next to the earlier king-move forest.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: paths.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$here/../king/forest/keys.sh" "$week" forest
for rank in 7 8;do
    k=$(grep "c8b$rank$" "$here/../shared/open")
    echo "$k" >"b$rank"
    grep "^$k" forest/paths >"b$rank.king"
    for advance in 5 6;do
        for m in b k n q r;do
            echo "${k}h3f4e5f4g2g3f4g3f8c5g3h2c5g1h2g1${m}a1g1h7h$advance"
        done >"b$rank.h$advance"
        "$week/check" --positions <"b$rank.h$advance" >"b$rank.h$advance.boards"
        [[ $(cut -f2 "b$rank.h$advance.boards"|sort -u|wc -l) == 1 ]]
    done
done
