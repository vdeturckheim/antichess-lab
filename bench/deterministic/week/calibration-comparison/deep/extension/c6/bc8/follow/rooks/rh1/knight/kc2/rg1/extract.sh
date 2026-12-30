#!/usr/bin/env bash
# Take exact subgraphs from the published 26.Kc3 strategy and replay the two later roots.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: extract.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN JOIN_LOG_SKIP
r=$(sed -n '2p' "$here/../../../../../rh4/rooks")
k=${r%h6c1a1c1}
h=${r}h8g8h4h2
zstd -dc "$here/strategy.zst" >1.dag
printf '%s\t1\n' "$k" >manifest
printf '%s\n' "$h" "${h}g3h2c1g1" >targets
"$week/join" --forest "$k" /dev/null /dev/null lower manifest . <targets >status
awk 'NF!=3||$2!=1||$3!=0{exit 1}END{if(NR!=2)exit 1}' status
cut -f1,2 status >lower/manifest
tail -n +2 "$here/signs" >expected
for c in verify-dag verify-dag-bits;do
    "$week/$c" lower <lower/manifest >"$c.tsv"
    cmp "$c.tsv" expected
done
awk 'NF!=6||$2!=1{exit 1}END{if(NR!=2)exit 1}' expected
cat expected
