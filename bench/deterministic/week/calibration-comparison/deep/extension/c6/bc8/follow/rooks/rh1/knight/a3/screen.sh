#!/usr/bin/env bash
# Check all rejected Black replies. Remaining choices have no assigned value.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: screen.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
k=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2a2a3f7f5c1g1h2g1bc3b4
echo "$k"|"$week/check" --positions | "$week/expand" | cut -f1 |sort >all
[[ $(wc -l <all) == 28 ]]
zstd -dc "$here/counters.zst" >trees
for c in check bits;do
    "$week/$c" <trees >"$c.tsv"
    cmp "$c.tsv" "$here/counters.tsv"
done
awk '$2!=1||a[$1]++{exit 1}END{if(NR!=22)exit 1}' check.tsv
{ cut -f1 check.tsv; sed "s/^/$k/" "$here/choices"; } |sort |cmp - all
echo 'After 31.Kb4 the 22 rejected Black moves lose. Six candidates remain in this screen.'
