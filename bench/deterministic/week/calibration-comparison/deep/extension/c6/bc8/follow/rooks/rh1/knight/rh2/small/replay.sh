#!/usr/bin/env bash
# Independently check the pilot outcomes from the complete opening.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(sed -n '2p' "$here/../../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5h4h2g3h2
i=0
for square in b4 b3 b2 d2 c4 c2;do
    i=$((i+1))
    knight=g5e6
    if [[ $square == d2 ]];then knight=g5e4;fi
    printf '%s\t1\n' "${root}c3${square}$knight" >>manifest
    zstd -dc "$here/$square.zst" >"$i.dag"
done
for tool in verify-dag verify-dag-bits;do
    "$week/$tool" . <manifest >"$tool.tsv"
    cmp "$tool.tsv" "$here/verified.tsv"
done
awk '$2!=-1||NF!=6{exit 1}END{if(NR!=6)exit 1}' "$here/verified.tsv"
echo 'The six knight replies win for Black under 32.Rh2 gxh2.'
