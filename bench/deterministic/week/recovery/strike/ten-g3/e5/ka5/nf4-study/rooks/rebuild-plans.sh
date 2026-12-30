#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
derive=$(realpath "${1:?path to compiled deriveall}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/blank"
: >"$tmp/empty"
zstd -qdc "$d/donors.zst" >"$tmp/donors"
zstd -qdc "$d/plan.tar.zst" |tar -xf - -C "$tmp"
i=0
while read -r key sign;do
    i=$((i+1))
    status=0
    WDL="$tmp/blank" JOIN_SELECT=1 "$derive" "$key" "$tmp/donors" "$tmp/empty" "$tmp/$i" >"$tmp/$i.gaps" || status=$?
    test "$status" -eq 2
    cmp "$tmp/$i.plan" "$tmp/$i/proposal"
    awk -v id="$i" '
        {pieces=$3;gsub(/[^a-zA-Z]/,"",pieces)}
        $2!="missing"||length(pieces)>4{exit 1}
        END{if(NR!=(id==1?691:1039))exit 1}
    ' "$tmp/$i.gaps"
done <"$d/manifest"
test "$i" = 2
echo 'Reconstructed both candidate plans. Complete and replay the move streams separately.'
