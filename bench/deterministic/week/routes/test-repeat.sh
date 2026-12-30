#!/usr/bin/env bash
# A legal ...Kd8 after a king promotion repeated the earlier board. One
# proposed switch used to abort a batch of 960 other search requests.
set -euo pipefail
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
root=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6c8b7c6b7d8d7b7a8kd7a4d1a4a7a5a4a5g8f6a5c7f6g4c7d6e7d6h2h3g4f2e1f2e8d7e2e3g7g5f2g3g5g4g3g4d7d8a1a2d8e7a2a1
if echo "${root}e7d8"|"$w/check" --positions >bad 2>log;then exit 1;fi
grep -q 'prefix repetition' log
printf '%s\t1\n' "$root" >graph
PRIOR_GRAPH=$tmp/graph "$w/repair" test.db "$root" black 0 1 16 4102444800 out
[[ -s out/variants && ! -s out/win.tsv ]]
cut -f1 out/variants|"$w/check" --positions >positions
grep -qx "$root" out/gaps
echo "PASS unsafe switch deferred and sibling probes retained"
