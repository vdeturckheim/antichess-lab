#!/usr/bin/env bash
# Add the last refutation to the ten checked streams and verify the parent.
set -euo pipefail
export LC_ALL=C
[[ $# == 5 ]] || { echo 'usage: assemble.sh WHITE_BIN RC8_CHECKED TEN_DIR KF6_DIR NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath "$1")
rc=$(realpath "$2")
ten=$(realpath "$3")
last=$(realpath "$4")
mkdir -- "$5"
cd "$5"
mkdir children
cat "$d/../ten/manifest" "$last/manifest" >manifest
for i in {1..10};do ln -s "$ten/streams/$i.dag" children/;done
ln -s "$last/streams/1.dag" children/11.dag
cut -f1 manifest |sort -u |cmp - "$ten/legal"
bash "$d/../rc8/assemble.sh" "$v" "$rc" join manifest children
cmp join/coverage "$d/coverage"
cmp join/verified <(head -1 "$d/sign")
sha256sum -c "$d/sha256"
tail -1 "$d/sign" |awk '{print $1 "\t1"}' >alternate
"$v/verify" join/out <alternate >alt
"${WHITE_BITS:-$v/verifybits}" join/out <alternate|cmp - alt
cmp alt <(tail -1 "$d/sign")
echo 'Verified 16.Kd1 against 15...Rd8 under both histories.'
