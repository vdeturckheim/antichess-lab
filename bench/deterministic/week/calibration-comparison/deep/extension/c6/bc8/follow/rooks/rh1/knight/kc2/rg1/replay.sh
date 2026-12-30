#!/usr/bin/env bash
# Verify just 26.Kc3 from the complete strategy, including its quiet clock.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
r=$(sed -n '2p' "$here/../../../../../rh4/rooks")
printf '%s\t1\n' "${r%h6c1a1c1}" >manifest
zstd -dc "$here/strategy.zst" >1.dag
[[ $(head -1 1.dag) == h6c1 && $(sed -n '2p;2q' 1.dag) == h8g8 ]]
head -1 "$here/signs" >expected
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" expected
done
awk -v k="${r%h6c1a1c1}" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' expected
cat expected
