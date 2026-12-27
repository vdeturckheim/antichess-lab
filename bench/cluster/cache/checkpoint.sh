#!/usr/bin/env bash
# Write only to a fresh private archive. The mutable index can be rebuilt.
set -euo pipefail
umask 077
test ! -e checkpoint.tar.zst
test ! -e pending.tar.zst
cp ../seed seeds.tsv
files=(results.db private/certificates.tsv e3/roots e3/journal seeds.tsv
       all.tsv extra targets rebuilt/status.tsv rebuilt/todo.tsv rebuilt/children.tsv
       baseline/status.tsv cursor stats manifest imported delta remote peer? buckets)
find rebuilt -maxdepth 1 -name '*.json' -print0 >joined.list
printf '%s\0' "${files[@]}" >>joined.list
tar -cf - --null -T joined.list | zstd -1 -T3 -q -o pending.tar.zst
zstd -tq pending.tar.zst
mv pending.tar.zst checkpoint.tar.zst
sha256sum checkpoint.tar.zst >checkpoint.sha256
du -h checkpoint.tar.zst
