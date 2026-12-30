#!/usr/bin/env bash
# Replay both histories even though the positions after 6.Kd1 coincide.
set -euo pipefail
export LC_ALL=C
unset WDL
umask 077
[[ $# == 2 ]] || { echo 'usage: check.sh BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
printf '%s\n' xc2c4b8c6d1a4d7d5a4c6b7c6c4d5d8d5g2g4c8g4e1d1 xc2c4b8c6d1a4d7d5c4d5d8d5a4c6b7c6g2g4c8g4e1d1 >keys
cmp keys "$d/roots"
zstd -qdc "$d/king.zst" >1.dag
ln 1.dag 2.dag
awk '{print $1,1}' keys >manifest
for v in verify-dag verify-dag-bits;do
    "$w/$v" . <manifest >"$v.tsv"
    awk 'NF!=6||$2!=1{exit 1}END{if(NR!=2)exit 1}' "$v.tsv"
    cut -f1 "$v.tsv" |cmp - keys
done
cmp verify-dag{,-bits}.tsv
cat verify-dag.tsv
touch COMPLETE
