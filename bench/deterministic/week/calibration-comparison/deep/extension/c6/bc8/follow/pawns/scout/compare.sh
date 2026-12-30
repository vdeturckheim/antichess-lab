#!/usr/bin/env bash
# Measure a fixed prefix of one policy. Neither cap hit is a game result.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: compare.sh FAST_BIN ROOT SEED NEW_DIR' >&2;exit 2; }
: "${WDL:?provide local antichess tables}"
fast=$(realpath "$1")
key=$2
seed=$(realpath "$3")
mkdir "$4";cd "$4"
unset HINT_KEY HINT_MOVES
step(){
    local id=$1
    shift
    local rc=0
    /usr/bin/time -q -o "$id.time" -f '%e\t%M' "$@" "$key" "$seed" 500000 8 /dev/null >"$id.moves" 2>"$id.log"||rc=$?
    [[ $rc == 1 && -s $id.moves ]]
    grep -qx budget "$id.log"
    if [[ $id != A1 ]];then cmp A1.moves "$id.moves";fi
    printf '%s\t%s\t' "$id" "$(wc -c <"$id.moves")"
    cat "$id.time"
}
step A1 "$fast/base/propose"
step B1 "$fast/propose"
step B2 "$fast/propose"
step A2 "$fast/base/propose"
# Test an incomplete donor. With an identical start and seed, all imported
# choices must match the cold stream. No proposal is an outcome.
head -c 50000 A1.moves >partial
HINT_KEY=$key HINT_MOVES=$PWD/partial step C1 "$fast/propose"
