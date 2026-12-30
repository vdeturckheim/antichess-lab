#!/usr/bin/env bash
# Regenerate the eleven finite searches, including the reopened second tier.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: discover.sh SPLIT NEW_DIR' >&2;exit 2; }
export LC_ALL=C WDL_PIECES=0
here=$(cd "$(dirname "$0")" && pwd)
split=$(realpath "$1")
mkdir "$2";cd "$2"
r=$(sed -n '2p' "$here/../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1
: >trees
: >gaps
while read -r m cap pn dn reused expanded used proved open rest;do
    [[ "$m" != suffix ]] || continue
    k=$r$m
    "$split" "$k" black "$cap" 14 4 1 "$m.gaps" >"$m.tree" 2>"$m.log"
    printf '%s\t%s\t%s\t%s\n' "$k" "$pn" "$dn" "$reused" |cmp - <(head -1 "$m.log")
    printf '%s,%s,%s,%s,%s\n' "$k" "$expanded" "$used" "$proved" "$open" |
        cmp - <(tail -1 "$m.log" |cut -d, -f1-5)
    cat "$m.tree" >>trees
    cat "$m.gaps" >>gaps
done <"$here/search.tsv"
cmp gaps "$here/gaps"
zstd -dc "$here/proofs.zst" |cmp - trees
