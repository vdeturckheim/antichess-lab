#!/usr/bin/env bash
# No database, GPU or generator required.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "${1:?path to built White DAG verifiers}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
key="$(cat "$d/../../root")g5d2e1d2d7c6a1a2c6b6f1h3e6e5h3c8a8c8e2e3g7g5"
printf '%s\t1\n' "$key" | cmp - "$d/manifest"
zstd -qdc "$d/proofs.zst" >"$tmp/1.dag"
for program in verify verifybits; do
    "$white/$program" "$tmp" <"$d/manifest" >"$tmp/$program"
    cmp "$d/sign.tsv" "$tmp/$program"
done
cat "$tmp/verify"
root=$(realpath "$d/../../../../../../../..")
"${CXX:-g++}" -std=c++23 -O3 -I"$white" -I"$root" -I"$root/bench/hard-search" \
    "$d/../../follow/trace.cpp" -o "$tmp/trace"
"$tmp/trace" "$key" "$tmp/1.dag" <"$d/lines.uci"
