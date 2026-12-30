#!/usr/bin/env bash
# Audit the open strategy and optionally fill its final gap with a new proof.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if (( $# > 1 )); then
    echo 'usage: verify.sh [one-gap-proof.tsv]' >&2
    exit 2
fi
bin=${B6_BIN:-$tmp}
if [[ -z ${B6_BIN:-} ]]; then
    c++ -std=c++23 -O3 -I"$repo" "$d/../../check.cpp" -o "$bin/check"
    c++ -std=c++23 -O3 -I"$repo" "$d/../shortcut/bits.cpp" -o "$bin/bits"
fi
c++ -std=c++23 -O3 "$repo/bench/frontier/expand.cpp" -o "$tmp/expand"

# All moves along this specific path have four bytes. Include the entire
# initial history so a stale en passant right or an earlier repetition fails.
root=xc2c4b7b5c4b5d7d6b5b6a7b6
hole=$(cat "$d/open.txt")
[[ "$hole" == "$root"* && ${#hole} == 129 ]]
"$bin/check" --positions < "$d/open.txt" > "$tmp/position"
[[ $(wc -l < "$tmp/position") == 1 ]]
for ((n=25; n<129; n+=4)); do
    echo "${hole:0:n}" >> "$tmp/all-parents"
    if (( (n - 25) % 8 == 4 )); then
        echo "${hole:0:n}" >> "$tmp/black-turns"
    fi
done
"$bin/check" --positions < "$tmp/black-turns" | "$tmp/expand" |
    awk -F'\t' -v path="$hole" 'index(path,$1)!=1{print $1}' |
    sort > "$tmp/wanted"

gzip -dc "$d/siblings.tsv.gz" > "$tmp/siblings"
"$bin/check" < "$tmp/siblings" > "$tmp/signs"
"$bin/bits" < "$tmp/siblings" | cmp - "$tmp/signs"
cut -f1 "$tmp/signs" | sort | cmp - "$tmp/wanted"
awk -F'\t' '
    $2 != 1 {exit 1}
    {total += $3}
    END {
        if (NR != 105 || total != 795445) exit 1
        print NR, "off-path wins verified across", total, "tree nodes"
    }
' "$tmp/signs" >&2

gzip -dc "$d/refuted.tsv.gz" > "$tmp/refuted"
"$bin/check" < "$tmp/refuted" > "$tmp/refuted.sign"
"$bin/bits" < "$tmp/refuted" | cmp - "$tmp/refuted.sign"
"$tmp/expand" < "$tmp/position" | cut -f1 | sort > "$tmp/legal"
cut -f1 "$tmp/refuted.sign" | sort > "$tmp/losing"
comm -23 "$tmp/legal" "$tmp/losing" > "$tmp/remaining"
awk '$2!=1 {exit 1} END{if (NR!=17)exit 1}' "$tmp/refuted.sign"
[[ $(wc -l < "$tmp/legal") == 34 && $(wc -l < "$tmp/remaining") == 17 ]]
echo "17 verified Black wins after 17 of 34 candidate White moves" >&2
echo "Other candidates: $(cut -c130- "$tmp/remaining" | paste -sd ' ' -)" >&2

if (( $# == 0 )); then
    echo "One unresolved position remains in the supplied strategy" >&2
    cat "$tmp/position"
    exit 0
fi

# Never manufacture a winning root from the partial strategy. Joining
# requires exactly one independently replayable White win under this key.
"$bin/check" < "$1" > "$tmp/gap.sign"
"$bin/bits" < "$1" | cmp - "$tmp/gap.sign"
awk -F'\t' -v k="$hole" '$1 != k || $2 != 1 {exit 1} END{if(NR!=1)exit 1}' "$tmp/gap.sign"
if [[ -z ${B6_BIN:-} ]]; then
    c++ -std=c++23 -O3 "$d/../../combine/combine.cpp" -o "$bin/combine"
fi
cat "$tmp/siblings" "$1" > "$tmp/complete"
"$bin/combine" "$tmp/all-parents" "$tmp/complete" |
    awk -F'\t' -v k="$root" '$1==k' > "$tmp/root"
"$bin/check" < "$tmp/root" > "$tmp/root.sign"
"$bin/bits" < "$tmp/root" | cmp - "$tmp/root.sign"
awk -F'\t' -v k="$root" '$1 != k || $2 != 1 {exit 1} END{if(NR!=1)exit 1}' "$tmp/root.sign"
cat "$tmp/root"
