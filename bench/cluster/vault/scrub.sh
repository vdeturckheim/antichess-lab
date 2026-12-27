#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
sha256sum -c --quiet bases.sha256
if [[ -e scrub ]];then
    while read -r r name anchor;do
        [[ $r =~ ^[0-3]$ ]] || continue
        echo "$anchor  shard-$r/$name/SHA256SUMS" |sha256sum -c --quiet -
    done <scrub
fi
for r in 0 1 2 3;do
    prior=genesis
    seq=0
    for dir in shard-"$r"/g????????;do
        name=$(printf 'g%08d' "$seq")
        [[ $dir == "shard-$r/$name" && $(cat "$dir/link") == "$r $name $prior" ]]
        (cd "$dir";sha256sum -c --quiet SHA256SUMS)
        prior=$(sha256sum "$dir/SHA256SUMS"|cut -d' ' -f1)
        seq=$((seq+1))
    done
    echo "$r $name $prior"
done
[[ $(sqlite3 -readonly ../results.db 'PRAGMA integrity_check') == ok ]]
echo 'SQLite integrity ok'
if [[ -e leaves/complete ]];then
    (cd leaves
     sha256sum -c --quiet archives.sha256
     for rank in 0 1 2 3;do
         (cd "$rank"; sha256sum -c --quiet SHA256SUMS
          [[ $(sqlite3 -readonly results.db 'PRAGMA integrity_check') == ok ]])
     done)
    echo 'Leaf replicas ok'
fi
