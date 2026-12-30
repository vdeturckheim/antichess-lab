#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo "usage: replay.sh WHITE_CHECKERS NEW_DIRECTORY" >&2; exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
k="$(cat "$here/../replies/anchor")d2e3c7d5d1d5f7f6"
printf "%s\t1\n" "$k" >manifest
cmp "$here/manifest" manifest
zstd -dc "$here/strategy.zst" >1.dag
mkdir short
head -1 1.dag >short/1.dag
for v in verify verifybits;do
    /usr/bin/time -f '%e\t%M' -o "$v.time" "$w/$v" "$PWD" <manifest >"$v.tsv"
    cmp "$here/sign.tsv" "$v.tsv"
    if "$w/$v" short <manifest >"$v.reject" 2>&1; then
        echo "unexpected acceptance by $v" >&2;exit 1
    fi
done
cmp verify.tsv verifybits.tsv
cat verify.tsv
