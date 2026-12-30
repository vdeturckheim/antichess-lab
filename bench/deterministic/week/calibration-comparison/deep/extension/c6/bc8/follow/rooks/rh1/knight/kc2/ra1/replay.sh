#!/usr/bin/env bash
# Verify the top-level strategy with independent full-history engines.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(sed -n '2p' "$here/../../../../../rh4/rooks")h8g8h4h2g3h2c1a1
printf '%s\t1\n' "$root" >manifest
zstd -dc "$here/strategy.zst" >1.dag
[[ $(head -1 1.dag) == f7f5 ]]
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/sign"
done
awk -v k="$root" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$here/sign"
echo 'Verified Black win against 29.Ra1 after 28.Rh2 gxh2.'
