#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: replay.sh WEEK_BIN NEW_DIRECTORY" >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
zstd -dc "$here/wins.zst" >trees
bash "$here/assemble.sh" "$bin" trees replay
cmp replay/check.tsv "$here/sign.tsv"
cmp replay/open "$here/open"
cmp replay/counts "$here/counts"
[[ ! -s replay/closed ]]
cat replay/counts
# The 14...Rxc2 proof is essential, even though capturing the king is legal.
k="$(cat "$here/anchor")g7g5b4b5c7b5c1a3b5a3d1a4a3c2d2c2a8c8"
awk -v cut="${k}a4d7c8c2" '$1!=cut' trees >partial
bash "$here/assemble.sh" "$bin" partial negative
{ cat replay/open;echo "$k"; }|sort >expected
sort negative/open|cmp - expected
