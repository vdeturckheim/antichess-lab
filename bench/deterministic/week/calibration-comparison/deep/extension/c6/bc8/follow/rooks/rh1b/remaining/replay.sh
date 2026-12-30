#!/usr/bin/env bash
# Replays the new leaves from the complete opening, then composes 32.Kd3.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"; cd "$2"
root=$(sed -n '2p' "$here/../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5c3d3
b=${root}c8d7
r=${b}h4h2g3h2
mkdir old new
awk -v b="$b" 'NR!=1{if(index($1,b)!=1 || $2!=-1)exit 1; print $1 "\t1"}END{if(NR!=8)exit 1}' "$here/../verified.tsv" >old/manifest
for i in {2..8};do zstd -dc "$here/../$i.zst" >"old/$((i-1)).dag";done
zstd -dc "$here/../../rh1/knight/proofs.zst" |awk -v b="$b" 'index($1,b)==1 && length($1)==length(b)+4' >siblings
[[ $(wc -l <siblings) == 17 ]]
i=0
for suffix in d3d2g5f3 d3c4g5e6 d3c3g5e4;do
    i=$((i+1))
    printf '%s\t1\n' "$r$suffix" >>new/manifest
    zstd -dc "$here/$i.zst" >"new/$i.dag"
done
for tool in verify-dag verify-dag-bits;do
    "$w/$tool" new <new/manifest >"new/$tool.tsv"
    cmp "new/$tool.tsv" "$here/verified.tsv"
done
awk '$2!=-1{exit 1}END{if(NR!=3)exit 1}' new/verify-dag.tsv
"$w/join" "$root" /dev/null siblings joined old/manifest old new/manifest new >gaps
[[ ! -s gaps && $(head -1 joined/1.dag) == c8d7 ]]
printf '%s\t1\n' "$root" >joined/manifest
for tool in verify-dag verify-dag-bits;do
    "$w/$tool" joined <joined/manifest >"joined/$tool.tsv"
done
cmp joined/verify-dag.tsv joined/verify-dag-bits.tsv
awk '$2!=1{exit 1}END{if(NR!=1)exit 1}' joined/verify-dag.tsv
cat joined/verify-dag.tsv
