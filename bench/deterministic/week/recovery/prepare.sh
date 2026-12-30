#!/usr/bin/env bash
# One shared book per rank. Initialize from frozen, replayable outcomes.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
dest=$(realpath -m "$2")
rank=$3
prefix=d1c2f7f5c2f5b7b5f5b5
branch=${prefix}c6b4b5d7
case $rank in
    0) jobs=("${branch}d8d7b1a3" "${branch}d8d7b1c3") ;;
    1) jobs=("${branch}e8d7b1a3" "${branch}e8d7b1c3") ;;
    2) jobs=("${branch}c8d7b1c3" "${branch}c8d7b1a3" "${branch}c8d7g2g4") ;;
    3) jobs=("${branch}b4a2a1a2" "${prefix}d7d6b5c6") ;;
    *) exit 2 ;;
esac
mkdir "$dest"
cd "$dest"
printf '%s\n' "${jobs[@]}" >tracks
printf 'xc2c4b8c6%s\n' "${jobs[@]}" |"$w/check" --positions >positions
for run in queen8 queen25 witness19 scoopfollow stitched19;do
    zstd -qdc "$p/data/$run/trees.zst"
done >seed
gzip -dc "$p/data/rook.gz" >>seed
for run in queen8 queen25 witness19 scoopfollow stitched19;do
    gzip -dc "$p/data/$run/keys.gz"
done >targets
for suffix in "${jobs[@]}";do
    k=xc2c4b8c6$suffix
    mkdir "$k"
    awk -v k="$k" 'index($1,k)==1{print $1,0}' targets|sort -u >"$k/black.plan"
done
cut -f1 seed |awk '{
    k=$1
    while(length(k)>29){
        k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
        print k
    }
}'|sort -u >parents
"$w/combine" parents seed >derived
for f in seed derived;do
    "$w/check" <"$f" >"$f.sign"
    "$w/bits" <"$f" |cmp - "$f.sign"
    "$w/book" checked.db add <"$f"
    zstd -q -T1 -1 --rm "$f"
done
"$w/book" checked.db check
touch PREPARED
