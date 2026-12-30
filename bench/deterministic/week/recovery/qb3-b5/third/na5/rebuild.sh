#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?week tools}")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
while read -r mode key side budget profile scale depth;do
  "$w/jobs/split" "$key" "$side" "$budget" "$profile" "$scale" "$depth" "$t/open" >"$t/out"
  case "$mode" in
    keep) cat "$t/out";;
    pair) sed -n 'p;s/d8d7f1b5c6b5d2e4d7d6/d8c7f1b5c6b5d2e4c7d6/p' "$t/out";;
    swap) sed -En 'p;s/(....)h1g1f7f6g1g7/f7f6h1g1\1g1g7/p' "$t/out";;
    black) cat "$t/out" >>"$t/black";;
    *) exit 1;;
  esac
done <"$d/selected.jobs" >"$t/white"
for side in black white; do
  sort "$t/$side" >"$t/expected"
  zstd -dcq "$d/$side.zst" |cmp - "$t/expected"
done
echo 'All selected witnesses regenerated.'
