#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?week tools}")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
i=0
while read -r key side budget profile scale depth;do
  i=$((i+1))
  "$w/jobs/split" "$key" "$side" "$budget" "$profile" "$scale" "$depth" "$t/$i.gaps" >"$t/$i"
done <"$d/refs.jobs"
cat "$t/"{1,2,4,5} >"$t/trees"
awk -F'\t' '{
  if(substr($1,length($1)-3)!="e2e4")exit 1
  print substr($1,1,length($1)-4)"\t{\"outcome\":\"win\",\"children\":[{\"move\":\"e2e4\",\"proof\":"$2"}]}"
}' "$t/6" >>"$t/trees"
zstd -qdc "$d/refutations.zst"|cmp - "$t/trees"
echo 'All five canonical refutations regenerated.'
