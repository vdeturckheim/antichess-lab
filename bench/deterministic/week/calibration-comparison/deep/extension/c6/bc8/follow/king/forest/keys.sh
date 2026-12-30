#!/usr/bin/env bash
# Keep all distinct paths through moves 29 and 30. The first occurrence
# of each final board fixes queue order for the shared safety witness.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: keys.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=$(realpath "$1")
export LC_ALL=C
mkdir "$2";cd "$2"
kids(){ echo "$1"|"$week/check" --positions|"$week/expand"|cut -f1|sort; }
for promo in b k n q r;do
    for rank in 7 8;do
        start=$(grep "c8b$rank$" "$here/../../shared/open")
        pre=${start}h3f4e5f4g2g3f4g3f8c5g3h2c5g1
        kids "$pre" >moves
        grep -qxF "${pre}h2g1$promo" moves
        [[ $(wc -l <moves) == 5 ]]
        k=${pre}h2g1${promo}a1g1
        kids "$k" |grep -E "b$rank[abc][678]$" |sed 's/$/g1g6h7g6/'
    done
done >paths
[[ $(sort -u paths|wc -l) == 65 ]]
"$week/check" --positions <paths >boards
awk -F '\t' 'NF!=2{exit 1} !seen[$2]++{print $1}' boards >keys
[[ $(wc -l <keys) == 9 ]]
while read -r key;do
    kids "$key" >legal
    grep -qxF "${key}h4h5" legal
    [[ $(wc -l <legal) == 12 ]]
    grep -vxF "${key}h4h5" legal
done <keys >losses
[[ $(wc -l <losses) == 99 ]]
