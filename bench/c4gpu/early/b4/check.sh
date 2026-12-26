#!/usr/bin/env bash
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$src/../../../.." && pwd)
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
"${CXX:-c++}" -O2 -std=c++20 -I"$repo" "$src/check.cpp" -o "$d/verify"
cp "$src"/{proofs,gaps,root}.tsv "$d/"
cd "$d"
for f in "$src"/proofs/*.json.gz;do
  gzip -dc "$f" >"$(basename "$f" .gz)"
done
./verify
cp "$src"/h3/{coverage.tsv,seed} "$d/"
./verify h3
