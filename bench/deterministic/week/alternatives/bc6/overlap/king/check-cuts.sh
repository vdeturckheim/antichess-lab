#!/usr/bin/env bash
# Audit the individual CPU witnesses under their discovery histories.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
mkdir "$2"; cd "$2"
i=0
for s in "$d"/*.sign;do
    ((++i))
    zstd -qdc "${s%.sign}.zst" >"$i.dag"
    cat "$s" >>expected
done
[[ $i == 13 ]]
cut -f1,2 expected >manifest
for v in verify verifybits;do
    /usr/bin/time -o "$v.time" -f '%e %M %x' "$white/$v" . <manifest >"$v.tsv"
    cmp "$v.tsv" expected
done
touch VERIFIED
