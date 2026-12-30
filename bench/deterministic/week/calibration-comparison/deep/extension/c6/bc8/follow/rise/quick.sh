#!/usr/bin/env bash
# Check the additional safety stream only. No external tables.
set -euo pipefail
[[ $# == 3 ]]||{ echo 'usage: quick.sh ne4 FOREST_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
tag=$1
[[ "$tag" == ne4 ]] || exit 2
tools=$(realpath "$2")
mkdir "$3";cd "$3"
bash "$here/roots.sh" "$tag" >keys
mapfile -t keys <keys
zstd -dc "$here/$tag.zst" >stream
for v in mail bits;do
    "$tools/$v" "${keys[@]}" <stream >"$v.stats"
    cmp "$v.stats" "$here/$tag.stats"
done
cat mail.stats
