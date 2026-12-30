#!/usr/bin/env bash
# Safety checkers take full histories. They do not read seeds or tables.
set -euo pipefail
[[ $# == 3 ]]||{ echo 'usage: replay.sh WEEK_BIN FOREST_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=$(realpath "$1")
tools=$(realpath "$2")
mkdir "$3";cd "$3"
bash "$here/../paths.sh" "$week" input
cat input/b7.h6 input/b8.h6 >paths
[[ $(sort -u paths|wc -l) == 10 ]]
mapfile -t keys <paths
zstd -dc "$here/h6.zst" >policy
for v in mail bits;do
    "$tools/$v" "${keys[@]}" <policy >"$v.stats"
    cmp "$v.stats" "$here/h6.stats"
done
cat mail.stats
