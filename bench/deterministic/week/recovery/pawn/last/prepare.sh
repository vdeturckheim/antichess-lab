#!/usr/bin/env bash
# A separate checkpoint for the five missing Black replies after 8.Qxc8.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
dest=$(realpath -m "$2")
mkdir "$dest"
cd "$dest"
d=$p/trials
(cd "$d";sha256sum --quiet -c SHA256SUMS)
prefix=xc2c4b8c6
m=d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5g2e8c8
echo "$prefix$m" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
gzip -dc "$d"/{finalwave,finaltwo,xcw}.gz |awk -v k="$prefix$m" 'index($1,k)==1' |cat - legal |sort -u >keys
zstd -dcq "$d/c8.zst" >trees
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s){exit 1}' keys sign
"$w/book" checked.db add <trees
"$w/book" checked.db check
awk 'FILENAME==ARGV[1]{s[$1]=$2;next}
    $1 in s{if(s[$1]!=1)exit 1;next}{print substr($1,10)}' sign legal >tracks
[[ $(wc -l <tracks) == 5 && $(wc -l <legal) == 6 ]]
sed 's/^/xc2c4b8c6/' tracks |"$w/check" --positions >positions
while read -r move;do
    k=$prefix$move
    mkdir "$k"
    awk -v k="$k" 'index($1,k)==1{print $1,0}' keys >"$k/white.plan"
done <tracks
touch PREPARED
wc -l keys sign tracks
