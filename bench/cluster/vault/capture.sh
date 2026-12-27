#!/usr/bin/env bash
set -euo pipefail
umask 077
export LC_ALL=C
rank=$1
[[ $rank =~ ^[0-3]$ ]]
exec 9>capture.lock
flock -n 9
(( $(df -Pk . | awk 'END{print $4}') > 100000000 ))
dest="shard-$rank"
mkdir -p "$dest"
tmp=$(mktemp -d .capture.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
last=$(find "$dest" -mindepth 1 -maxdepth 1 -type d -name 'g[0-9]*' -printf '%f\n' |sort|tail -1)
seq=0
prior=genesis
if [[ -n $last ]];then
    [[ $last =~ ^g[0-9]{8}$ ]]
    seq=$((10#$(cut -c2- <<<"$last")+1))
    prior=$(sha256sum "$dest/$last/SHA256SUMS"|cut -d' ' -f1)
fi
name=$(printf 'g%08d' "$seq")
printf '%s %s %s\n' "$rank" "$name" "$prior" >"$tmp/link"
guard(){
    local n=$2
    (( n<=65536 )) || n=65536
    dd if="$1" bs=64K iflag=skip_bytes,count_bytes skip=$(($2-n)) count="$n" status=none |sha256sum|cut -d' ' -f1
}
# Capture the journal cut before the registration cut.
measure(){
    local source=$1 file=$2 size start=0 old inode prev
    inode=$(stat -c '%d:%i' "$source")
    size=$(stat -c %s "$source")
    if [[ -n $last ]];then
        read -r _ start old prev <"$dest/$last/$file.range"
        [[ $prev == "$inode" && $size -ge $start && $(guard "$source" "$start") == "$old" ]]
    fi
    (( size > 0 ))
    [[ $(dd if="$source" bs=1 skip=$((size-1)) count=1 status=none |wc -l) == 1 ]]
    echo "$start $size $(guard "$source" "$size") $inode" >"$tmp/$file.range"
}
pack(){
    local source=$1 file=$2 start end digest inode
    read -r start end digest inode <"$tmp/$file.range"
    dd if="$source" bs=4M iflag=skip_bytes,count_bytes skip="$start" count="$((end-start))" status=none |
        zstd -q -1 -T2 -o "$tmp/$file.zst"
    [[ $(stat -c '%d:%i' "$source") == "$inode" && $(guard "$source" "$end") == "$digest" ]]
    [[ $(zstd -dc "$tmp/$file.zst"|wc -c) == "$((end-start))" ]]
}
measure ../../trees/certificates.tsv proofs
measure ../../all.tsv positions
cp ../../seed "$tmp/seed"
if [[ -n $last ]];then
    cmp "$dest/$last/seed" "$tmp/seed"
    if awk '$1!=$2{exit 1}' "$tmp"/*.range;then echo unchanged;exit 0;fi
fi
pack ../../trees/certificates.tsv proofs
pack ../../all.tsv positions
date -u +%FT%TZ >"$tmp/time"
(cd "$tmp";sha256sum link time seed *.range *.zst >SHA256SUMS)
chmod 400 "$tmp"/*
sync -f "$tmp"
test ! -e "$dest/$name"
mv -T "$tmp" "$dest/$name"
chmod 500 "$dest/$name"
sync -f "$dest"
echo "$rank $name $(du -sb "$dest/$name"|cut -f1)"
