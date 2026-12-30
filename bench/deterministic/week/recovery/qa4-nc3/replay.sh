#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 1; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
zstd -qdc "$d/trees.zst" >trees.tsv
"$w/check" <trees.tsv >sign
"$w/bits" <trees.tsv |cmp - sign
cmp "$d/trees.sign" sign
sed -n '2p;8p;9p' "$d/targets" |cmp - <(cut -f1 sign)
sed -n '10p' "$d/targets" |awk '{print $1 "\t1"}' >manifest
zstd -qdc "$d/win.zst" >1.dag
"$w/verify-dag" . <manifest >dag.sign
"$w/verify-dag-bits" . <manifest |cmp - dag.sign
cmp "$d/dag.sign" dag.sign
cat sign dag.sign |awk '$2!=1{exit 1} END{if(NR!=4)exit 1}'
sed '2d;8d;9d;10d' "$d/targets" >remaining
echo 'Four Black wins verified. Six histories remain open in this sample.'
