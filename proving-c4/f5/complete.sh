#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")"
src=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -O3 -std=c++23 cover.cpp -o "$tmp/cover"
ln -s "$src/dags" "$tmp/dags"
mkdir "$tmp/streams"
for f in finish/streams/*.xz;do xz -dc "$f" > "$tmp/streams/$(basename "$f" .xz)";done
(cd "$tmp"; ./cover 2>leaves; sort -u leaves >frontier)
xz -dc finish/frontier.tsv.xz |diff - "$tmp/frontier"
bash finish/verify.sh
echo 'Verified all 19 replies, including all 20 after 12...f4 13.a8=K'
