#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?week tools}")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
k=xc2c4b8c6d1b3b7b5b3b5
while read -r tag key side slots profile scale depth;do
  "$w/jobs/split" "$key" "$side" "$slots" "$profile" "$scale" "$depth" "$t/gaps" >"$t/witness"
  case $tag in
    white|all) cat "$t/witness";;
    swap) sed "s/^${k}g7g5b5g5c6e5g5g8e5c4/${k}g7g5b5g5c6a5g5g8a5c4/" "$t/witness";;
    knight)
      cat "$t/witness"
      sed -n 's/d7d8e8d8g2g4c4d2c1d2/d7d8c4d2c1d2e8d8g2g4/p' "$t/witness";;
    *) exit 1;;
  esac
done <"$d/selected.jobs" >"$t/trees"
sort "$t/trees" >"$t/expected"
zstd -qdc "$d/trees.zst" |cmp - "$t/expected"
bash "$d/replay.sh" "$w"
