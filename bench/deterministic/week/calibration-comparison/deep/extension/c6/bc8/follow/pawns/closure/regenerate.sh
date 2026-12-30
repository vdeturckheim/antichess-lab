#!/usr/bin/env bash
# Optional construction from the two h5 positions. Final replay is offline.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: regenerate.sh WEEK_BIN PILOT_BIN POLICY_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to local table paths}"
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
pilot=$(realpath "$2")
policy=$(realpath "$3")
mkdir "$4";cd "$4"
export LC_ALL=C WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1
unset HINT_KEY HINT_MOVES
bash "$here/build.sh" join
bash "$here/../guard/build.sh" "$pilot" tools
bash "$here/../scout/fast.sh" "$policy" scout
bash "$here/../../king/forest/build.sh" forest
bash "$here/../paths.sh" "$bin" input
while read -r rank;do
    base=b$rank
    key=$(head -1 "input/$base.h5")
    if [[ $rank == 7 ]];then
        tools/guarded "${key}g1g4h5g4" 4 217000000 14 4 >b7.seed 2>b7.log
    elif [[ $rank == 8 ]];then
        : >b8.seed
        for king in c8 a7 a8 b7 c7;do
            cap=21500000
            if [[ $king == b7 ]];then cap=82700000;fi
            tools/guarded "${key}a2a4b8${king}g1g4h5g4" 4 "$cap" 14 4 >"$king.plan" 2>"$king.log"
            cat "$king.plan" >>b8.seed
        done
    else
        exit 1
    fi
    scout/propose "$key" "$base.seed" 25100000 8 /dev/null >"$base.moves" 2>"$base.search"
    zstd -dc "$here/$base.zst" |cmp - "$base.moves"
done <"$here/covered"
bash "$here/replay.sh" "$bin" forest join verified
