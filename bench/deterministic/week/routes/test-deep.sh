#!/usr/bin/env bash
# This exact 51-ply path was silently dropped from a 10.e4 proposal.
set -euo pipefail
export LC_ALL=C
unset NOMINATIONS PRIOR_GRAPH REPAIR_EXPORT
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
key=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7e8d7b1a3b4a2a1a2e7e6a2a1f8a3b2a3d8g5e2e4g5d2e1d2g8e7g1e2a7a5d2e3h8e8e2d4d7d8d4e6c8e6e3e2e6c4e2e3c4f1h1f1e7d5e4d5e8e3f2e3d8d7d5d6c7d6f1f6g7f6g2g4d7e7a1a2a5a4a2a1h7h5g4h5
[[ ${#key} == 205 ]]
echo "$key"|"$w/check" --positions >positions
"$w/expand" <positions|cut -f1 >children
[[ -s children ]]
# No search budget, no stored values and no inference. The legal leaf
# still needs work, even when it is the only outstanding obligation.
"$w/repair" empty.db "$key" black 0 1 16 4102444800 deep
[[ ! -s deep/win.tsv ]]
echo "$key"|cmp - deep/gaps
awk '$4||$5||$6!=1{exit 1}' deep/report
# The same test with the leaf reached from an ancestor on the target side.
parent=${key%g4h5}
printf '%s\t0\n' "$key" >seed
PRIOR_GRAPH=$PWD/seed "$w/repair" empty.db "$parent" white 0 1 16 4102444800 above
[[ ! -s above/win.tsv ]]
echo "$key"|cmp - above/gaps
echo 'PASS deep CPU obligations retained'
