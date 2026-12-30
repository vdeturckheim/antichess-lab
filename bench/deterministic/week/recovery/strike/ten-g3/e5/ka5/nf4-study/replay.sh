#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "${1:?path to built White DAG verifiers}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=$(cat "$d/../root")
kc5=${base}g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2c1d2g6f4d2f4e5f4b4c5
for reply in a7a5 a7a6 c7c6 c8b8 c8d8 c8e8 c8h8 f4f3 g7g6 h7h5 h7h6;do
    printf '%s\t1\n' "${kc5}${reply}"
done >"$tmp/manifest"
cmp "$d/manifest" "$tmp/manifest"
zstd -qdc "$d/strategy.tar.zst" |tar -xf - -C "$tmp"
for p in verify verifybits;do
    "$white/$p" "$tmp" <"$tmp/manifest" >"$tmp/$p"
    cmp "$d/sign.tsv" "$tmp/$p"
done
awk '$2!=1 {exit 1} END {if(NR!=11) exit 1;print NR " White wins replayed by both checkers"}' "$tmp/verify"
