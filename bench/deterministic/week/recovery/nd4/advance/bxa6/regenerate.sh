#!/usr/bin/env bash
# Reproduce the certificate rows using CPU DFPN, with WDL disabled.
set -euo pipefail
export LC_ALL=C WDL_PIECES=0
[[ $# == 2 ]] || { echo 'usage: regenerate.sh SPLIT NEW_DIR' >&2;exit 1; }
s=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
while read -r trial side slots profile scale depth history _;do
    case $trial in
        nc1/*) name=rook ;;
        w8/*) name=eight ;;
        q1a/*|q2a/*) name=nine ;;
        *) continue ;;
    esac
    "$s" "$history" "$side" "$slots" "$profile" "$scale" "$depth" left >>"$name" 2>>stats
done <"$d/split.tsv"
cmp "$d/rxa6.tsv" rook
for i in eight nine; do
    sort "$i" >"$i.tsv"
    zstd -qdc "$d/$i.zst" |cmp - "$i.tsv"
done
