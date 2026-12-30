#!/usr/bin/env bash
# Build one strategy against every reply to 20.e4. The final input is
# the Zstandard compressed White stream following the later 22...Rd2.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
k=$(cd "$(dirname "$0")/.." && pwd)
white=$(realpath "$1")
rd2=$(realpath "$2")
mkdir "$3";cd "$3"
h=$k/h-first
root=$(cat "$k/root")g3g4a5b4c3b4h8d8g4g5e7g6
e4=${root}e3e4
zstd -qdc "$k/counters.zst"|awk -v k="$e4" 'index($1,k)==1&&length($1)==length(k)+4' >trees
[[ $(wc -l <trees) == 21 ]]
mkdir inputs
zstd -qdc "$k/bishop/strategy.zst" >inputs/1.dag
printf '%s\t1\n' "${e4}d8d2" >manifest
for push in h7h6 h7h5;do
    echo "${e4}${push}g5h6g7h6c1h6"
done >paths
# Both forced captures lead to the same placement, side and clock.
# The joiner uses one set of moves. The final replay checks both paths.
start=$(head -1 paths)
gzip -dc "$h/trees.tsv.gz"|awk -F'\t' -v s="$start" '{print s $1 "\t" $2}' >>trees
[[ $(wc -l <trees) == 39 ]]
i=1
while read -r move;do
    i=$((i+1))
    zstd -qdc "$h/$move.zst" >"inputs/$i.dag"
    printf '%s\t1\n' "$start$move" >>manifest
done <"$h/moves"
[[ $i == 4 ]]
zstd -qdc "$rd2" >inputs/5.dag
printf '%s\t1\n' "${start}d8d2" >>manifest
/usr/bin/time -f '%e\t%M' -o join.time "$white/join" "$root" paths trees candidate manifest inputs >holes
[[ ! -s holes && $(head -1 candidate/1.dag) == e3e4 ]]
printf '%s\t1\n' "$root" >candidate/manifest
for t in verify verifybits;do
    /usr/bin/time -f '%e\t%M' -o "$t.time" "$white/$t" candidate <candidate/manifest >"$t.tsv"
done
cmp verify.tsv verifybits.tsv
awk -v k="$root" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' verify.tsv
zstd -q -8 -c candidate/1.dag >win.zst
cat verify.tsv
