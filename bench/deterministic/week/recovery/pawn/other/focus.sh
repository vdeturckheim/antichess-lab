#!/usr/bin/env bash
# Fresh, separate checkpoints for the two remaining replies to 7.Qxe8.
set -euo pipefail
umask 077
export LC_ALL=C
w=$(realpath "$1")
dest=$(realpath -m "$2")
rank=$3
k=d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8
case $rank in
    0) moves=("${k}d5d2b1d2" "${k}d5d2e1d2");;
    2) moves=("${k}d5g2f1g2" "${k}d5g2e8c8" "${k}d5g2e8f8");;
    *) exit 2;;
esac
p=$(cd "$(dirname "$0")" && pwd)
(cd "$p";sha256sum --quiet -c SHA256SUMS)
mkdir "$dest"
cd "$dest"
printf '%s\n' "${moves[@]}" >tracks
printf 'xc2c4b8c6%s\n' "${moves[@]}" |"$w/check" --positions >positions
"$w/book" checked.db check
: >keys
for n in alternates{,B,C};do
    gzip -dc "$p/$n.gz" >batch
    "$w/check" <batch >batch.sign
    "$w/bits" <batch |cmp - batch.sign
    "$w/book" checked.db add <batch
    gzip -dc "$p/$n.keys.gz" >>keys
done
"$w/book" checked.db check
for m in "${moves[@]}";do
    root=xc2c4b8c6$m
    mkdir "$root"
    awk -v k="$root" 'index($1,k)==1 {print $1,0}' keys |sort -u >"$root/black.plan"
done
touch PREPARED
