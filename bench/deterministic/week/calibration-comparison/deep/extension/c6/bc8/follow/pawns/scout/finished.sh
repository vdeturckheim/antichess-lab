#!/usr/bin/env bash
# Complete the smaller existing White safety certificate all the way to
# independent verification. Compare the full output of both proposers.
set -euo pipefail
[[ $# == 3 ]]||{ echo 'usage: finished.sh FAST_BIN POLICY_BIN NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?provide local antichess tables}"
here=$(cd "$(dirname "$0")"&&pwd)
king=$here/../../king
fast=$(realpath "$1")
policy=$(realpath "$2")
mkdir "$3";cd "$3"
unset HINT_KEY HINT_MOVES
export WDL_PIECES=6
key=$(cat "$king/root")
zstd -dc "$king/white-seed.zst" >seed
zstd -dc "$king/white.zst" >expected
run(){
    local id=$1 prog=$2
    /usr/bin/time -q -f '%e\t%M' -o "$id.time" "$prog" "$key" seed 3200000 8 /dev/null >"$id.moves" 2>"$id.log"
    cmp expected "$id.moves"
    printf '%s\t%s\t' "$id" "$(wc -c <"$id.moves")"
    cat "$id.time"
    for v in mail bits;do
        /usr/bin/time -q -f '%e\t%M' -o "$id.$v.time" "$policy/$v" "$key" <"$id.moves" >"$id.$v"
        cmp "$king/white.stats" "$id.$v"
        printf '%s.%s\t-\t' "$id" "$v"
        cat "$id.$v.time"
    done
}
run A1 "$fast/base/propose"
run B1 "$fast/propose"
