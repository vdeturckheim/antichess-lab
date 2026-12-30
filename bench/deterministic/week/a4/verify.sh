#!/usr/bin/env bash
# Check the Black strategy from 3...Bh3. Optionally close it with new proofs.
set -euo pipefail
export LC_ALL=C
if (( $# > 1 )); then
    echo 'usage: verify.sh [all-gap-proofs.tsv]' >&2
    exit 2
fi
d=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
root=xc2c4b7b5c4b5d7d6a2a4c8h3
bin=${A4_BIN:-$tmp}
if [[ -z ${A4_BIN:-} ]]; then
    c++ -std=c++23 -O3 -I"$d/../../../.." "$d/../../check.cpp" -o "$bin/check"
    c++ -std=c++23 -O3 -I"$d/../../../.." "$d/../shortcut/bits.cpp" -o "$bin/bits"
fi
c++ -std=c++23 -O3 -I"$d/../../../.." "$d/siblings.cpp" -o "$tmp/siblings"
"$tmp/siblings" "$root" "$tmp/parents" < "$d/open.txt" | sort > "$tmp/wanted"

audit() {
    "$bin/check" < "$1" > "$tmp/signs"
    "$bin/bits" < "$1" | cmp - "$tmp/signs"
    cut -f1 "$tmp/signs" | sort | cmp - "$2"
    awk -v expected="$3" '$2!=expected {exit 1} {n+=$3}
        END {if(!NR)exit 1;print NR, "certificates across", n, "nodes"}' "$tmp/signs" >&2
}

gzip -dc "$d/closed.tsv.gz" > "$tmp/closed"
audit "$tmp/closed" "$tmp/wanted" 1
if (( $# == 0 )); then
    echo "Unresolved positions in the Black strategy" >&2
    "$bin/check" --positions < "$d/open.txt"
    exit 0
fi

# Require all gaps under their true opening histories, even when two keys
# reach the same board. Reject a refutation or a missing or duplicate row.
sort "$d/open.txt" > "$tmp/live"
audit "$1" "$tmp/live" 1
if [[ -z ${A4_BIN:-} ]]; then
    c++ -std=c++23 -O3 -I"$d/../../../.." "$d/../../combine/combine.cpp" -o "$bin/combine"
fi
cat "$1" "$tmp/closed" > "$tmp/all"
"$bin/combine" "$tmp/parents" "$tmp/all" |
    awk -F'\t' -v k="$root" '$1==k' > "$tmp/proof"
echo "$root" > "$tmp/root"
audit "$tmp/proof" "$tmp/root" -1
cat "$tmp/proof"
