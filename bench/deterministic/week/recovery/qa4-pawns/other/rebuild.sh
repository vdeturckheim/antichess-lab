#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?week tools}")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
while read -r key side slots profile scale height; do
  "$w/jobs/split" "$key" "$side" "$slots" "$profile" "$scale" "$height" "$t/gaps" >>"$t/raw"
done <"$d/rebuild.jobs"
zstd -dcq "$d/trees.zst" |sort >"$t/expected"
awk -F'\t' 'NR==FNR{want[$0]=1;next} $0 in want && !printed[$0]++' "$t/expected" "$t/raw" |sort >"$t/selected"
cmp "$t/selected" "$t/expected"
bash "$d/replay.sh" "$w"
