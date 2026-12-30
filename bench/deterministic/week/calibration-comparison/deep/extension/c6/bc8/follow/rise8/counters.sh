#!/usr/bin/env bash
# Two definite Black wins ruling out White rook choices after ...g2.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: counters.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
key=$(bash "$here/../rise/roots.sh" ne8|sed -n 8p)f3f4e5f4g2g3f4g3h1h4g3g2
zstd -dc "$here/black.zst" >trees
printf '%s\t-1\t104113\n%s\t1\t84964\n' "${key}h4a4f8h6" "${key}h4h3" >expected
for v in check bits;do
    "$bin/$v" <trees >"$v.tsv"
    cmp "$v.tsv" expected
done
cat check.tsv
