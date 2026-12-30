#!/usr/bin/env bash
# The six new policies have no external endgame dependencies.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: quick.sh CHECKERS NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
tools=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$here/../rise/roots.sh" ne8 |sed '5d;8d' >keys
mapfile -t keys <keys
zstd -dc "$here/six.zst" >stream
for v in mail bits;do
    "$tools/$v" "${keys[@]}" <stream >"$v.stats"
    cmp "$v.stats" "$here/six.stats"
done
cat mail.stats
