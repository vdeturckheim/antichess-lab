#!/usr/bin/env bash
# Never point recovery at a live directory. A failed restore has no READY marker.
set -euo pipefail
umask 077
export LC_ALL=C
rank=$1
out=$2
[[ $rank =~ ^[0-3]$ ]]
mkdir "$out"
mkdir "$out/trees"
seq=0
prior=genesis
append(){
    local file=$1 dest=$2 start end digest inode
    read -r start end digest inode <"$dir/$file.range"
    [[ $start == "$(stat -c %s "$dest")" ]]
    zstd -dc "$dir/$file.zst" >>"$dest"
    [[ $end == "$(stat -c %s "$dest")" ]]
    [[ $(tail -c 65536 "$dest"|sha256sum|cut -d' ' -f1) == "$digest" ]]
}
touch "$out"/{all.tsv,trees/certificates.tsv}
for dir in shard-"$rank"/g????????;do
    name=$(printf 'g%08d' "$seq")
    [[ $dir == "shard-$rank/$name" && $(cat "$dir/link") == "$rank $name $prior" ]]
    (cd "$dir";sha256sum -c --quiet SHA256SUMS)
    if ((seq==0));then cp "$dir/seed" "$out/seed";fi
    cmp "$dir/seed" "$out/seed"
    append positions "$out/all.tsv"
    append proofs "$out/trees/certificates.tsv"
    prior=$(sha256sum "$dir/SHA256SUMS"|cut -d' ' -f1)
    seq=$((seq+1))
done
((seq>0))
if [[ -n "${EXPECTED:-}" ]];then [[ $prior == "$EXPECTED" ]];fi
echo "$rank $name $prior" >"$out/READY"
