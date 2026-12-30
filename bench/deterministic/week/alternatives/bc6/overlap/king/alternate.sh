#!/usr/bin/env bash
# Run the same winning policy under the alternate, legal opening history.
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
first=$(realpath "$2")
test -f "$first/VERIFIED"
cmp "$first/merged/verify.tsv" "$d/first.tsv"
mkdir "$3"; cd "$3"
cp "$first/merged/1.dag" 1.dag
printf '%s\t1\n' xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3b7b5c4b5c8a6b5a6e7e5b1a3d8g5g2g3g5e3f2e3e8e7 >manifest
for name in verify verifybits;do
/usr/bin/time -o "$name.time" -f '%e %M %x' "$white/$name" . <manifest >"$name.tsv"
done
cmp verify.tsv verifybits.tsv
cut -f1,2 verify.tsv|cmp - manifest
cmp verify.tsv "$d/second.tsv"
cat verify.tsv
touch VERIFIED
