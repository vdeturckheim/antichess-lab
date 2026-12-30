#!/usr/bin/env bash
# Propose a single White strategy after 20...Rd2. No outcome is read
# from a tablebase. A complete independent replay is the acceptance test.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
k=$(cd "$(dirname "$0")/.." && pwd)
white=$(realpath "$1")
mkdir "$2";cd "$2"
start=$(cat "$k/root")g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2
bishop=${start}c1d2
zstd -qdc "$k/counters.zst" |awk -v b="$bishop" 'index($1,b)==1' >trees
[[ $(wc -l <trees) == 13 ]]
mkdir first knight rooks
for move in g6e7 g6h8 h7h6 h7h5;do
    printf '%s\t1\n' "$bishop$move"
done >first/manifest
zstd -qdc "$k/knight-ends/compact/merged.zst" >first/1.dag
zstd -qdc "$k/nh8/strategy.zst" >first/2.dag
zstd -qdc "$k/next/strategy.zst" >first/3.dag
ln first/3.dag first/4.dag
q=$k/nf4-study
zstd -qdc "$q/strategy.tar.zst" |tar -xf - -C knight
zstd -qdc "$q/rooks/strategy.tar.zst" |tar -xf - -C rooks
zstd -qdc "$q/rf8/strategy.zst" >rooks/3.dag
cat "$q/rooks/manifest" >rooks/manifest
printf '%s\t1\n' "${bishop}g6f4d2f4e5f4b4c5c8f8" >>rooks/manifest
/usr/bin/time -f '%e\t%M' -o join.time "$white/join" "$start" /dev/null trees candidate \
    first/manifest first "$q/manifest" knight rooks/manifest rooks >holes
[[ ! -s holes && $(head -1 candidate/1.dag) == c1d2 ]]
printf '%s\t1\n' "$start" >candidate/manifest
for tool in verify verifybits;do
    /usr/bin/time -f '%e\t%M' -o "$tool.time" "$white/$tool" candidate <candidate/manifest >"$tool.tsv"
done
cmp verify.tsv verifybits.tsv
awk -v k="$start" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify.tsv
zstd -q -8 -c candidate/1.dag >strategy.zst
cat verify.tsv
