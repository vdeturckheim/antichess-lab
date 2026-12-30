#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
r=$(cat "$p/root")
zstd -qdc "$p/trees.zst" | "$w/check" | cmp - "$p/sign.tsv"
zstd -qdc "$p/trees.zst" | "$w/bits" | cmp - "$p/sign.tsv"
awk -v r="$r" '
$2!=1 || index($1,r)!=1 || seen[$1]++ {exit 1}
{n+=$3}
END{if(NR!=16 || n!=135018 || !seen[r "e7f6"] || !seen[r "h8h3g1h3e7f6"])exit 1
    print NR, "verified trees,", n, "nodes"}' "$p/sign.tsv"
if [[ $# == 2 ]]; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    WDL_PIECES=0 "$2" "${r}e7f6f3f4" white 52500000 14 4 4 "$tmp/gaps" >"$tmp/direct"
    [[ ! -s "$tmp/gaps" ]]
    echo "${r}h8h3g1h3e7f6f3f4" |"$w/check" --positions >"$tmp/other"
    "$w/graft" "$tmp/direct" "$tmp/other" >"$tmp/reordered"
    awk -F '\t' '{printf "%s\t{\"outcome\":\"win\",\"children\":[{\"move\":\"f3f4\",\"proof\":%s}]}\n",substr($1,1,length($1)-4),$2}' \
        "$tmp/direct" "$tmp/reordered" >"$tmp/parents"
    tail -2 "$p/sign.tsv" >"$tmp/expected"
    "$w/check" <"$tmp/parents" |cmp - "$tmp/expected"
    "$w/bits" <"$tmp/parents" |cmp - "$tmp/expected"
fi
