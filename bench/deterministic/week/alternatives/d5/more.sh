#!/usr/bin/env bash
# Replay known solver cases in off-on-on-off order within each history.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
echo suffix,sharing,expanded,used,revisits,certified,nodes,verified_us
for move in h3f1h1f1c7c5 f7f6a2a6b7a6b1a3h3c8h1a1e8d7 f7f{5,6}a2a6b7a6b1a3h3f1h1f1{c7c5,a6a5};do
    "$p/compare.sh" "$1" "$2" "$3" "$move" |awk -v m="$move" 'NR>1{print m "," $0}'
done
