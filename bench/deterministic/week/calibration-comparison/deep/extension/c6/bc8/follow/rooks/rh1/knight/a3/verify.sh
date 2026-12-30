#!/usr/bin/env bash
# Self-contained replay for the highest root under 28.Rh2 gxh2 29.a3.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: verify.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
key=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2a2a3
printf '%s\t1\n' "$key" >manifest
zstd -dc "$here/strategy.zst" >1.dag
[[ $(head -1 1.dag) == f7f5 ]]
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/sign"
done
awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$here/sign"
echo 'Verified Black win after 28.Rh2 gxh2 29.a3 by 29...f5.'
