#!/usr/bin/env bash
# Add White's verified win against ...Rf7 to the previous partial strategy.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: extend.sh WHITE_BIN REPLAY_DIR NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath "$1")
base=$(realpath "$2")
mkdir -- "$3"
cd "$3"
mkdir out dag
k=$(grep 'h7f7$' "$base/actual")
[[ ${#k} == 137 ]]
other=${k/b8a6a4a6c8a6/c8a6a4a6b8a6}
[[ $other != "$k" ]]
printf '%s\t1\n' "$k" "$other" >dual
zstd -dqc "$d/rf7/strategy.zst"|"$base/ranks" decode white "$k" >out/1.dag 2>size
cmp size "$d/rf7/size"
sha256sum -c "$d/rf7/sha256"
ln out/1.dag out/2.dag
"$v/verify" out <dual >array &
pid=$!
"$v/verifybits" out <dual >bits
wait "$pid"
cmp array bits
cmp array "$d/rf7/verify"
cut -f1 dual|cmp - <(cut -f1 array)
awk '$2!=1{exit 1}END{if(NR!=2)exit 1}' array
cat "$base/manifest" >manifest
head -1 dual >>manifest
for i in {1..95};do ln -s "$base/dag/$i.dag" "dag/$i.dag";done
ln out/1.dag dag/96.dag
code=0
/usr/bin/time -f '%e %U %M %x' -o stitch.time "$base/stitch" white "${k:0:57}" manifest dag >partial 2>unresolved ||code=$?
[[ $code == 2 ]]
awk '$1=="missing"{print $2}' unresolved|sort >left
grep -vxF "$k" "$base/actual" |cmp - left
cat unresolved
