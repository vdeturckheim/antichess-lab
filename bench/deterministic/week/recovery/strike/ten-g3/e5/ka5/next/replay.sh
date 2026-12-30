#!/usr/bin/env bash
# All six histories have different starting keys, so each gets an independent replay.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "${1:?path to built White DAG verifiers}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=$(cat "$d/../root")
[[ $base == *b6a5d2c3g8e7 ]]
for line in "${base}g3g4a5b4c3b4h8d8" \
            "${base%????????????}g8e7d2c3b6a5g3g4a5b4c3b4h8d8" \
            "${base%????}a5b4c3b4g8e7g3g4h8d8"; do
    for push in h7h6 h7h5; do
        printf '%s\t1\n' "${line}g4g5e7g6e3e4d8d2c1d2${push}"
    done
done >"$tmp/manifest"
cmp "$d/manifest" "$tmp/manifest"
zstd -qdc "$d/strategy.zst" >"$tmp/1.dag"
for i in 2 3 4 5 6; do ln "$tmp/1.dag" "$tmp/$i.dag";done
head -n2 "$tmp/1.dag" |cmp - <(printf 'g5h6\nd2h6\n')
for program in verify verifybits; do
    "$white/$program" "$tmp" < "$tmp/manifest" > "$tmp/$program"
    cmp "$d/sign.tsv" "$tmp/$program"
done
awk '$2!=1{exit 1} END{if(NR!=6)exit 1}' "$tmp/verify"
echo 'Both checkers verified the White strategy under all six prefixes.'
