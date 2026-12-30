#!/usr/bin/env bash
# Verify a partial Black strategy and separate White counterexamples.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
root=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6c8b7c6b7d8d7b7a8kd7a4d1a4
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bin=${KING_BIN:-$tmp}
flags=(-std=c++23 -O3 -I"$d/../../../..")
if [[ -z ${KING_BIN:-} ]]; then
    c++ "${flags[@]}" "$d/../../check.cpp" -o "$bin/check"
    c++ "${flags[@]}" "$d/../shortcut/bits.cpp" -o "$bin/bits"
fi
c++ "${flags[@]}" "$d/../a4/siblings.cpp" -o "$tmp/siblings"
"$tmp/siblings" "$root" "$tmp/parents" < "$d/open.txt" | sort > "$tmp/required"
for side in black white; do
    gzip -dc "$d/$side.tsv.gz" > "$tmp/$side"
    "$bin/check" < "$tmp/$side" > "$tmp/$side.sign"
    "$bin/bits" < "$tmp/$side" | cmp - "$tmp/$side.sign"
    cmp "$tmp/$side.sign" "$d/$side.sign"
    awk -v side="$side" -v root="$root" '
       $2 != 1 || index($1,root) != 1 {exit 1}
       {nodes+=$3}
       END {if (!NR) exit 1; print side, NR, "certificates,", nodes, "nodes"}
    ' "$tmp/$side.sign"
    cut -f1 "$tmp/$side.sign" | "$bin/check" --positions |
        awk -v turn="${side:0:1}" '$3 != turn {exit 1}'
done
cut -f1 "$tmp/black.sign" | sort | cmp - "$tmp/required"
echo "Unresolved histories for this Black strategy"
"$bin/check" --positions < "$d/open.txt"
