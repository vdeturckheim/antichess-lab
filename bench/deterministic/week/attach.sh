#!/usr/bin/env bash
# Attach one checked partial strategy to its assigned worker while idle.
# A graph contains only legal move histories. It cannot assert a game value.
set -euo pipefail
umask 077
export LC_ALL=C
src=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
exec 9>coordinator.lock
flock -n 9
k=xc2c4b7b5c4b5d7d6b5b6a7b6
grep -qx "${k:0:21}" seed
mkdir -p plans
dest=$(mktemp -d "plans/partial.XXXXXXXX")
bash "$src/b6/verify-duel.sh" "$w" >"$dest/screen"
B6_BIN=$w/jobs bash "$src/b6/twin/verify.sh" >"$dest/open"
gzip -dc "$src/b6/twin/ordinary.tsv.gz" |"$w/book" pool.db add
gzip -dc "$src/b6/siblings.tsv.gz" "$src/b6/refuted.tsv.gz" "$src"/b6/duel/{A,B,C,D}/combined.tsv.gz |"$w/book" pool.db add
{ gzip -dc "$src/b6/siblings.tsv.gz" |cut -f1;cat "$src/b6/open.txt"; } |
    awk '{print $1"\t0"}' >"$dest/path"
PRIOR_GRAPH=$dest/path "$w/repair" pool.db "$k" white 0 1 16 4102444800 "$dest/state"
if [[ -s $dest/state/win.tsv ]];then
    "$w/check" <"$dest/state/win.tsv" >"$dest/signs"
    "$w/bits" <"$dest/state/win.tsv"|cmp - "$dest/signs"
    "$w/book" pool.db add <"$dest/state/win.tsv"
else
    cmp "$src/b6/open.txt" "$dest/state/gaps"
    if [[ -e plans/$k.white ]];then cp -p "plans/$k.white" "$dest/previous";fi
    cp "$dest/state/graph" "$dest/next"
    mv -Tf "$dest/next" "plans/$k.white"
    printf '%s\twhite\n' "$k" >focus.tsv
fi
cat "$dest/state/report"
