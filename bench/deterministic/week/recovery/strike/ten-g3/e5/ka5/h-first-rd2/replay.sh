#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "${1:?path to built White DAG verifiers}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=$(cat "$d/../root")
key=${base}g3g4a5b4c3b4h8d8g4g5e7g6e3e4h7h6g5h6g7h6c1h6d8d2
printf '%s\t1\n' "$key" |cmp - "$d/manifest"
zstd -qdc "$d/strategy.zst" >"$tmp/1.dag"
test "$(head -1 "$tmp/1.dag")" = h6d2
for p in verify verifybits;do
    "$white/$p" "$tmp" <"$d/manifest" >"$tmp/$p"
    cmp "$d/sign.tsv" "$tmp/$p"
done
awk '$2!=1 {exit 1} END {if(NR!=1) exit 1;print "White win replayed by both checkers"}' "$tmp/verify"
