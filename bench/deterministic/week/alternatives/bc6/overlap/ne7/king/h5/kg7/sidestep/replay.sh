#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
zstd -qdc "$d/1.dag.zst" >1.dag
head -1 1.dag |cmp - <(echo b3c1)
cut -f1,2 "$d/sign.tsv" >manifest
for v in verify verifybits;do
    "$w/$v" . <manifest >"$v"
    cmp "$d/sign.tsv" "$v"
done
cat verify
