#!/usr/bin/env bash
# Check both target colors, multiple roots, independently parsed histories,
# and failure on truncated, extra, malformed, or side-inverted input.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: negatives.sh STAGED_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/../../recovery/strike/ten-g3/pilot/partition")
s=$(realpath "$1")
mkdir "$2";cd "$2"
reject(){
    local rc=0
    "$@" >bad.log 2>&1 || rc=$?
    [[ $rc == 1 ]] || { echo "unexpected exit $rc" >&2;exit 1; }
}
for side in black white;do
    mkdir "$side";pushd "$side" >/dev/null
    if [[ $side == black ]];then
        array=$s/week/verify-dag
        bits=$s/pilot/black/verifybits
        opposite=$s/white/verifybits
        zstd -qdc "$p/better.zst" >1.dag
        head -1 "$p/better.tsv" >expected
    else
        array=$s/white/verify
        bits=$s/white/verifybits
        opposite=$s/week/verify-dag-bits
        zstd -qdc "$p/e4/5.zst" >1.dag
        sed -n '5p' "$p/e4/result.tsv" >expected
    fi
    cut -f1,2 expected >manifest
    "$array" . <manifest |cmp - expected
    "$bits" . <manifest |cmp - expected
    reject "$opposite" . <manifest
    cp 1.dag original
    sed '$d' original >1.dag
    reject "$bits" . <manifest
    { cat original;echo a1a1; } >1.dag
    reject "$bits" . <manifest
    sed '1s/.*/h9h9/' original >1.dag
    reject "$bits" . <manifest
    cp original 1.dag;cp original 2.dag
    cat manifest manifest >doubled
    reject "$bits" . <doubled
    reject "$bits" . <<<"xa1a1 1"
    reject "$bits" . <<<"xb1c3b8c6c3b1c6b8 1"
    reject "$bits" . < /dev/null
    reject "$bits" . <<<"xc2c4 0"
    echo "$side checked"
    popd >/dev/null
done
