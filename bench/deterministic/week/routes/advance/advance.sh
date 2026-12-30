#!/usr/bin/env bash
# Execute from a worker state directory. With no --install use a new DB.
set -euo pipefail
umask 077
export LC_ALL=C
[[ $# == 2 || ( $# == 3 && $3 == --install ) ]] || { echo 'usage: advance.sh TOOLS NEW_DIR [--install]' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
state=$PWD
mkdir "$2"
cd "$2"
out=$PWD
if [[ $# == 3 ]];then
    [[ -s $state/routes.rank && -s $state/pool.db && -s $state/catalog ]]
    [[ $(stat -c %d .) == "$(stat -c %d "$state")" ]]
    exec 9>"$state/schedules/update.lock"
    flock -w 120 9
    cp "$state/catalog" previous
    bash "$week/routes/catalog.sh" >original
    cmp previous original
fi
g++ -std=c++23 -O3 -I"$repo" "$week/armsprint/census/tree.cpp" -o decode
zstd -qdc "$week/armsprint/nh6/route.zst" |./decode decode >siblings
gzip -dc "$week/b6/siblings.tsv.gz" |awk -F'\t' 'length($1)<=89' >support
for r in 0 1 2 3;do zstd -qdc "$week/b6/reorder/rank$r/trees.zst";done >>support
cat siblings "$d/bh3.tsv" >>support
pivot=$(cat "$week/armsprint/nh6/key")g7g5f1h3c8h3g1h3
zstd -qdc "$week/armsprint/g5/trees.zst" |awk -F'\t' -v k="$pivot" '$1==k' >>support
"$w/check" <support >checked
"$w/bits" <support |cmp - checked
awk 'NF!=3 || $2!=1 || p[$1]++{exit 1} END{if(NR!=224)exit 1}' checked
bash "$d/catalog.sh" >more
# Build from an empty local copy first so a peer's unrelated proofs can
# never hide a missing sibling. Confirm all 6 schedules and full histories.
"$w/book" dry.db add <support
"$w/routes" dry.db <more
awk '$3!="open" || $4!=0 || $6!=1 || $7!=1 {exit 1} END{if(NR!=6)exit 1}' routes.tsv
awk '{print $4,$5,$2,$1,1}' more |sort >assigned
awk '{print $1,$2,$3,$4,$5}' tasks.tsv |sort |cmp - assigned
cut -f2 tasks.tsv |"$w/check" --positions |awk '{print $2,$3,$5}'|sort -u >boards
[[ $(wc -l <boards) == 6 ]]
cat routes.tsv
if [[ $# == 3 ]];then
    cat previous more >proposed
    "$w/book" "$state/pool.db" add <support
    mkdir preview
    (cd preview
     "$w/routes" "$state/pool.db" <../proposed
     if [[ -s new.tsv ]];then
        "$w/check" <new.tsv >audit
        "$w/bits" <new.tsv |cmp - audit
     fi
     for r in 0 1 2 3;do
        awk -v r="$r" '$1==r' tasks.tsv >"local$r"
        for inner in 0 1;do awk -v inner="$inner" -f "$week/routes/seeds.awk" "local$r" >"seeds$r.$inner";done
     done)
    cmp previous "$state/catalog"
    cp proposed next
    mv -Tf next "$state/catalog"
    flock -u 9
    bash "$week/routes/refresh.sh" "$w" "$state" "$(<"$state/routes.rank")"
    cmp proposed "$state/catalog"
    cat "$state/routes.current/routes.tsv" >applied
fi
touch COMPLETE
