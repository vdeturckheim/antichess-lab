#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: replay.sh WHITE_CHECKERS NEW_DIRECTORY' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
white=$(realpath "$1")
mkdir "$2";cd "$2"
base=$(cat "$here/../../dxe6last/anchor")
mkdir proofs
for i in 1 2;do zstd -dc "$here/$i.zst" >"proofs/$i.dag";done
for a in a7a6 a7a5; do
    sed "s/^\(${base}\)a7a6/\1$a/" "$here/manifest" >"$a.manifest"
    for v in verify verifybits;do
        "$white/$v" proofs <"$a.manifest" >"$a.$v"
        sed "s/^\(${base}\)a7a6/\1$a/" "$here/results.tsv"|cmp - "$a.$v"
        awk '$2!=1{exit 1}END{if(NR!=2)exit 1}' "$a.$v"
    done
    cat "$a.verify"
done
