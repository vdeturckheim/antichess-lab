#!/usr/bin/env bash
# Compare distinct histories. The donor is truncated and is never taken
# as an outcome. The move streams can differ after the first cache hit.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: paired.sh FAST_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?provide local antichess tables}"
here=$(cd "$(dirname "$0")"&&pwd)
fast=$(realpath "$1")
mkdir "$2";cd "$2"
mapfile -t keys <"$here/roots"
for n in 1 2 3;do zstd -dc "$here/$n.zst" >"$n.seed";done
unset HINT_KEY HINT_MOVES
run(){
    local tag=$1 key=$2 seed=$3 rc=0
    /usr/bin/time -q -f '%e\t%M' -o "$tag.time" "$fast/propose" "$key" "$seed" 395000 8 /dev/null >"$tag.moves" 2>"$tag.log"||rc=$?
    [[ $rc == 1 && -s $tag.moves ]]
    grep -qx budget "$tag.log"
    local count
    count=$(awk '$1==250000{print $5}' "$tag.log")
    if [[ $tag == donor && -z $count ]];then count=-;fi
    [[ -n $count ]]
    printf '%s\t%s\t%s\t' "$tag" "$count" "$(wc -c <"$tag.moves")"
    cat "$tag.time"
}
run donor "${keys[0]}" 1.seed
head -c 135000 donor.moves >partial
[[ $(wc -c <partial) == 135000 ]]
run cold "${keys[2]}" 3.seed
HINT_KEY=${keys[0]} HINT_MOVES=$PWD/partial run warm "${keys[2]}" 3.seed
grep -q '^donor .* imported ' warm.log
