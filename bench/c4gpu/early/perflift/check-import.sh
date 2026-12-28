#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir trees incoming
printf 'xa1a2\t0\nxb1b2\t1\nxc1c2\t0\n' >latest.tsv
touch incoming/{xa1a2,xb1b2,xc1c2,xd1d2}.json
echo keep >trees/xc1c2.json
bash "$p/../../../cluster/critical/import.sh" "$PWD/trees" --stage-only
[[ -f trees/xa1a2.json && ! -e incoming/xa1a2.json ]]
[[ -f incoming/xb1b2.json && -f incoming/xd1d2.json ]]
[[ -f incoming/xc1c2.json && $(cat trees/xc1c2.json) == keep ]]
echo 'staging passed'
