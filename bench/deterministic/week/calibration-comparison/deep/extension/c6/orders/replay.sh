#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
zstd -dc "$here/wins.zst" >trees
for v in check bits;do
    "$bin/$v" <trees >"$v.tsv"
    cmp "$here/sign.tsv" "$v.tsv"
done
bash "$here/assemble.sh" "$bin" trees replay
cmp replay/check.tsv "$here/checked.tsv"
cmp replay/counts "$here/counts"
cmp replay/open "$here/open"
# One missing White response invalidates the strategy against 10.Ke1.
k="$(cat "$here/anchor")d2e1"
awk -v bad="${k}a8d8d1d7" '$1!=bad' trees >cut
bash "$here/assemble.sh" "$bin" cut negative >/dev/null
{ cat replay/open;echo "$k"; }|LC_ALL=C sort >expected
LC_ALL=C sort negative/open|cmp - expected
