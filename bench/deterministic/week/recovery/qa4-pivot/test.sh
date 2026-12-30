#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
: >"$tmp/empty"
bash "$d/assemble.sh" "$1" "$tmp/empty" "$tmp/test"
[[ ! -s "$tmp/test/qa4.tsv" ]]
zstd -qdc "$d/black.zst" |awk '$1~/a4c6b7c6c4d5d8d5g2g3$/ {sub(/g2g3\t/,"g2g4\t");print}' >"$tmp/wrong"
[[ $(wc -l <"$tmp/wrong") == 1 ]]
for name in wrong test/white;do
  if bash "$d/assemble.sh" "$1" "$tmp/$name" "$tmp/reject-${name##*/}" >/dev/null 2>&1;then
    echo "Accepted invalid proof input $name" >&2
    exit 1
  fi
done
echo 'Rejected incorrect history and unrelated proofs.'
