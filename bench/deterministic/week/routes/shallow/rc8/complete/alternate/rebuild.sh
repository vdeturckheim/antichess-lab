#!/usr/bin/env bash
# Reassemble the alternative 98-stream parent from the 96-input checkpoint.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: rebuild.sh WHITE_BIN REPLAY_DIR EXTENDED_DIR NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath "$1")
base=$(realpath "$2")
prev=$(realpath "$3")
mkdir -- "$4"
cd "$4"
mkdir dag out
cp "$prev/manifest" manifest
for i in {1..96};do ln -s "$prev/dag/$i.dag" "dag/$i.dag";done
i=96
for l in a e;do
    ((++i))
    k=$(head -1 "$d/../$l.dual"|cut -f1)
    grep -Fxq "$k" "$prev/left"
    printf '%s\t1\n' "$k" >>manifest
    zstd -qdc "$d/$l.zst"|"$base/ranks" decode white "$k" >"dag/$i.dag" 2>"$l.size"
    cmp "$l.size" "$d/$l.size"
done
root=$(head -1 "$d/../dual"|cut -f1)
"$base/stitch" white "$root" manifest dag >out/1.dag 2>log
cmp log "$d/log"
sha256sum -c "$d/sha256"
ln out/1.dag out/2.dag
"$v/verify" out <"$d/../dual" >array &
pid=$!
"$v/verifybits" out <"$d/../dual" >bits
wait "$pid"
cmp array bits
cmp array "$d/array"
cut -f2- array
