#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "${1:?path to built white DAG verifiers}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=$(cat "$d/../root")
n7=${base}g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2c1d2g6e7
c5=${n7}g5g6h7g6d2h6g7h6c4c5
while read -r reply;do
    case "$reply" in
        e7g6) key=${n7}g5g6$reply ;;
        e7d5e4d5????|????) key=${c5}$reply ;;
        *) exit 1 ;;
    esac
    printf '%s\t1\n' "$key"
done <"$d/replies" >"$tmp/manifest"
cmp "$d/manifest" "$tmp/manifest"
zstd -qdc "$d/strategy.tar.zst" | tar -xf - -C "$tmp"
for p in verify verifybits;do
    "$white/$p" "$tmp" < "$tmp/manifest" > "$tmp/$p"
    cmp "$d/sign.tsv" "$tmp/$p"
done
awk '$2!=1 {exit 1} END {if(!NR) exit 1;print NR " White wins replayed by both checkers"}' "$tmp/verify"
