#!/usr/bin/env bash
# Rebuild the safety candidate covering a single root at a time.
set -euo pipefail
[[ $# == 3 ]]||{ echo 'usage: regenerate.sh PILOT_BIN POLICY_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to table paths}"
here=$(cd "$(dirname "$0")"&&pwd)
pilot=$(realpath "$1")
policy=$(realpath "$2")
mkdir "$3";cd "$3"
export LC_ALL=C PILOT_PRUNE=6 WDL_PIECES=6 PILOT_SIDE=white PILOT_SIGN=1
unset BULK_PREFIX HINT_KEY HINT_MOVES
bash "$here/../pawns/guard/build.sh" "$pilot" guard
bash "$here/../pawns/scout/fast.sh" "$policy" scout
bash "$here/../king/forest/build.sh" forest
bash "$here/../rise/bulk.sh" "$policy" scout bulk
bash "$here/../rise/check.sh" forest checks
bash "$here/partial.sh" "$pilot" guard partial
bash "$here/keys.sh" >keys
while read -r tag k;do
    case $tag in
        king) slots=30000000;scale=4 ;;
        queen) slots=43700000;scale=4 ;;
        ng5) slots=22700000;scale=4 ;;
        kd7) slots=34500000;scale=0 ;;
        kd8)
            PILOT_SIGN=-1 partial/branch "${k}h4h3" 4 25100000 14 0 >main 2>main.log
            for m in d8e8 h7g5;do
                guard/guarded "${k}h4h3$m" 4 21000000 14 0 >"$m" 2>"$m.log"
            done
            guard/guarded "${k}h4h3d8d7" 4 75300000 14 4 >last 2>last.log
            cat main d8e8 h7g5 last >"$tag.plan"
            ;;
        *) exit 1 ;;
    esac
    if [[ $tag != kd8 ]];then
        guard/guarded "$k" 4 "$slots" 14 "$scale" >"$tag.plan" 2>"$tag.log"
    fi
    BULK_CAP=53000000 bulk/propose "$k" "$tag.plan" >"$tag.stream" 2>"$tag.propose.log"
    zstd -dc "$here/$tag.zst" |cmp - "$tag.stream"
    for v in bits mail;do
        POLICY_STATES=59200000 "checks/$v" "$k" <"$tag.stream" >"$tag.$v"
        cmp "$tag.$v" "$here/$tag.stats"
    done
done <keys
