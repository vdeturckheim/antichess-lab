#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "${1:?path to White DAG verifiers}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g5="$(cat "$d/../../root")g3g4a5b4c3b4h8d8g4g5"
printf '%s\t1\n%s\t1\n' "${g5}h7h6" "${g5}h7h5" |cmp - "$d/manifest"
zstd -qdc "$d/strategy.zst" >"$tmp/1.dag"
ln "$tmp/1.dag" "$tmp/2.dag"
head -n3 "$tmp/1.dag" |cmp - <(printf 'g5h6\nf2f4\ne3f4\n')
for p in verify verifybits;do
  "$white/$p" "$tmp" <"$d/manifest" >"$tmp/$p"
  cmp "$d/sign.tsv" "$tmp/$p"
done
awk '$2!=1{exit 1} END{if(NR!=2)exit 1}' "$tmp/verify"
echo 'Both White wins verified with full opening histories.'
