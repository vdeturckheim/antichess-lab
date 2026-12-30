#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
derive=$(realpath "${1:?path to compiled deriveall}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/blank"
: >"$tmp/empty"
zstd -qdc "$d/donors.zst" >"$tmp/donors"
zstd -qdc "$d/plan.zst" >"$tmp/reference"
read -r key sign <"$d/manifest"
test "$sign" = 1
status=0
WDL="$tmp/blank" JOIN_SELECT=1 "$derive" "$key" "$tmp/donors" "$tmp/empty" "$tmp/result" >"$tmp/gaps" || status=$?
test "$status" -eq 2
cmp "$tmp/reference" "$tmp/result/proposal"
awk '
    {pieces=$3;gsub(/[^a-zA-Z]/,"",pieces)}
    $2!="missing"||length(pieces)>4{exit 1}
    END{if(NR!=3783)exit 1}
' "$tmp/gaps"
echo 'Rebuilt plan with 3,783 endgame exits. Use regenerate.sh for completion.'
