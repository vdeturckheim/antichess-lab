#!/usr/bin/env bash
# Run after CPU and GPU returns. Publish the next disjoint assignment
# atomically. A crash cannot convert an unfinished cut into a solved one.
set -euo pipefail
umask 077
export LC_ALL=C
bin=$(realpath "$1")
home=$(realpath "$2")
rank=$3
[[ $rank =~ ^[0-3]$ ]]
cd "$home"
mkdir -p schedules
exec 7>schedules/update.lock
flock 7
tmp=$(mktemp -d "$home/schedules/.pending.XXXXXXXX")
cd "$tmp"
"$bin/routes" "$home/pool.db" <"$home/catalog"
if [[ -s new.tsv ]];then
    "$bin/check" <new.tsv >signs
    "$bin/bits" <new.tsv|cmp - signs
    "$bin/book" "$home/pool.db" add <new.tsv
    zstd -q -1 -T1 --rm new.tsv
else rm new.tsv;fi
awk -F'\t' -v i="$rank" '$1==i' tasks.tsv >local.tsv
# The small schedule contains costs and exact keys. Keep an immutable
# generation for each distinct state and any newly assembled witnesses.
sha256sum -- * >SHA256SUMS
hash=$(sha256sum SHA256SUMS |cut -d' ' -f1)
cd "$home"
if [[ -d schedules/$hash ]];then
    (cd "schedules/$hash";sha256sum -c --quiet --strict SHA256SUMS)
    cmp "$tmp/SHA256SUMS" "schedules/$hash/SHA256SUMS"
    rm -rf "$tmp"
else
    mv -T "$tmp" "schedules/$hash"
fi
ln -sfn "schedules/$hash" schedules.next
mv -Tf schedules.next routes.current
printf '%s\t%s\n' "$(date +%s)" "$hash" >>schedules/log
