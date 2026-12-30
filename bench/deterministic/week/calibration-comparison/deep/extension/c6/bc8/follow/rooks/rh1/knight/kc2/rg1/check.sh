#!/usr/bin/env bash
# Independently check each member of a newly connected forest.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: check.sh WEEK_BIN CONNECT_DIR NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
src=$(realpath "$2")
mkdir "$3";cd "$3"
r=$(sed -n '2p' "$here/../../../../../rh4/rooks")
kc=${r%h6c1a1c1}
h2=${r}h8g8h4h2
printf '%s\t1\n' "$kc" "$h2" "${h2}g3h2c1g1" >manifest
cmp manifest "$src/joined/manifest"
for tool in verify-dag verify-dag-bits;do
    /usr/bin/time -o "$tool.time" -f '%e %U %M' "$week/$tool" "$src/joined" <manifest >"$tool.tsv"
done
cmp verify-dag.tsv verify-dag-bits.tsv
awk 'NF!=6||$2!=1||seen[$1]++{exit 1}END{if(NR!=3)exit 1}' verify-dag.tsv
cat verify-dag.tsv
