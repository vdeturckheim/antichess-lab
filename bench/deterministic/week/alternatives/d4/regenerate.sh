#!/usr/bin/env bash
# Re-run only the certificate-producing CPU searches, sequentially.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
split=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
root=xc2c4b8c6d2d4c6d4d1d4
for play in a7a5 a7a6 a8b8 b7b6 c7c5 c7c6 d7d6 e7e5 e7e6 f7f5 f7f6 g8f6 h7h5 h7h6; do
    "$split" "$root$play" white 3000000 14 4 1 gap >>roots
    test ! -s gap
done
"$split" "${root}d7d5d4a7" white 107000000 14 5 11 gap |sort >branch
join=$(sed -n '2p' "$here/data/joins")
"$split" "$join" white 112000000 14 5 6 gap |awk 'length($1)==97'|sort >leaves
"$split" "${join}h3c8" white 47000000 0 0 6 gap >c8parts
[[ $(wc -l <gap) == 1 ]]
"$split" "$(cat gap)" white 77000000 0 0 8 end >>c8parts
test ! -s end
cut -f1 c8parts|awk '{k=$1;while(length(k)>97){k=substr(k,1,length(k)-4);print k}}'|sort -u >parents
"$(dirname "$split")/combine" parents c8parts |awk 'length($1)==97' >>leaves
sort -o leaves leaves
for name in roots branch leaves;do
    gzip -dc "$here/data/$name.tsv.gz"|cmp - "$name"
done
echo 'CPU certificates reproduced'
