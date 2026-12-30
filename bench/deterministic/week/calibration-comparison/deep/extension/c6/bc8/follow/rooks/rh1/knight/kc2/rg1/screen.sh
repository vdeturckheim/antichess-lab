#!/usr/bin/env bash
# Optional regeneration of all 17 direct trees from seven bounded runs.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: screen.sh SPLIT WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C WDL_PIECES=0
here=$(cd "$(dirname "$0")" && pwd)
split=$(realpath "$1")
week=$(realpath "$2")
mkdir "$3";cd "$3"
p=$(sed -n '2p' "$here/../../../../../rh4/rooks")h8g8h4h2g3h2c1g1h2g1b
while read -r suffix slots expanded used count gaps rest;do
    [[ $suffix != suffix ]] ||continue
    "$split" "$p$suffix" black "$slots" 14 4 1 "$suffix.gaps" >"$suffix.tree" 2>"$suffix.log"
    [[ $(wc -l <"$suffix.tree") == "$count" && $(wc -l <"$suffix.gaps") == "$gaps" ]]
    cat "$suffix.tree" >>trees
done <"$here/screen.tsv"
for tool in check bits;do
    "$week/$tool" <trees >"$tool.tsv"
    cmp "$tool.tsv" "$here/direct.tsv"
done
zstd -dc "$here/direct.zst" |cmp - trees
echo 'Reproduced all 17 direct trees.'
