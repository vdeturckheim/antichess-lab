#!/usr/bin/env bash
# Compare short checkpoint output including the cap exit. Then exercise
# out-of-range caps, an oversized board and a bad policy byte.
set -euo pipefail
export LC_ALL=C WDL_PIECES=6
[[ $# == 3 ]] || { echo 'usage: test.sh FLAT_BIN INDEXED_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")/.." && pwd)
a=$(realpath "$1")
b=$(realpath "$2")
export WDL=$(realpath "${WDL:?supply the local table directory}")
mkdir "$3"
cd "$3"
zstd -qdc "$d/black-seed.zst" >seed
zstd -qdc "$d/black.zst" >expected
key=$(head -1 "$d/key")
for impl in a b;do
    if "${!impl}/propose" "$key" seed 1440000 8 expected black >"$impl.out" 2>"$impl.log";then
        echo 'expected a budget exit' >&2; exit 1
    fi
    grep -qx budget "$impl.log"
done
test -s a.out
cmp a.log b.log
cmp a.out b.out
cmp -n "$(wc -c <a.out)" a.out expected
printf '\377' >bad
reject(){
    if "$b/propose" "$1" seed "$2" 8 "$3" black >reject.out 2>reject.log;then
        echo 'unexpected success' >&2; exit 1
    fi
    test ! -s reject.out && test -s reject.log
}
reject "$key" 15 expected
reject "$key" 600000001 expected
reject xc2c4 1440000 expected
reject "$key" 1440000 bad
echo 'Matching checkpoint, invalid inputs rejected.'
