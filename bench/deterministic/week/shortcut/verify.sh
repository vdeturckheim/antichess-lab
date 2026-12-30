#!/usr/bin/env bash
# Reconstruct both prefixes. Verify each from the starting array.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
if [[ $# -eq 1 ]]; then
    bin=$1
else
    bin=$out
    c++ -std=c++23 -O3 -I"$repo" "$d/../../check.cpp" -o "$bin/check"
    c++ -std=c++23 -O3 -I"$repo" "$d/bits.cpp" -o "$bin/bits"
fi
gzip -dc "$d/ordinary.tsv.gz" > "$out/ordinary"
sed 's/^xc2c4b7b5c4b5d7d6a2a3a7a6/xc2c4b7b5c4b5d7d6a2a3a7a5/' "$out/ordinary" > "$out/both"
cat "$out/ordinary" >> "$out/both"
# The b5 pawn cannot capture an empty a6 unless a7-a5 was the last move.
sed 's/^xc2c4b7b5c4b5d7d6a2a3a7a6/xc2c4b7b5c4b5d7d6a2a3h7h6/' "$out/ordinary" > "$out/stale"
sed 's/"move":"b5a6"/"move":"b5b6"/' "$out/ordinary" > "$out/quiet"
for checker in check bits; do
    "$bin/$checker" < "$out/both" > "$out/$checker.sign"
    cmp "$d/twins.sign" "$out/$checker.sign"
    for bad in stale quiet; do
        if "$bin/$checker" < "$out/$bad" > /dev/null 2>&1; then
            echo "invalid input accepted by $checker" >&2
            exit 1
        fi
    done
done
cat "$out/bits.sign"
