#!/usr/bin/env bash
# Check the selected move, exact opening history and full strategy against
# all legal responses. No search, database or table files are needed.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
k=$(cd "$(dirname "$0")/.." && pwd)
white=$(realpath "$1")
mkdir "$2";cd "$2"
key=$(cat "$k/root")g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2
printf '%s\t1\n' "$key" >manifest
zstd -qdc "$k/bishop/strategy.zst" >1.dag
[[ $(head -1 1.dag) == c1d2 ]]
for tool in verify verifybits;do
    "$white/$tool" . <manifest >"$tool.tsv"
    cmp "$k/bishop/verify.tsv" "$tool.tsv"
done
awk -v k="$key" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' verify.tsv
cat verify.tsv
