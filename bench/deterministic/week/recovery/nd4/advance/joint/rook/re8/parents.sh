#!/usr/bin/env bash
# Use the exact decoded subproof, then verify the two earlier roots separately.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=1
[[ $# == 4 ]] || { echo 'usage: parents.sh WEEK_BIN PILOT_BIN DECODED_DAG NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
p=$(realpath "$2")
stream=$(realpath "$3")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$4"
cd "$4"
echo "$(head -1 "$d/digests")  $stream" |sha256sum -c -
zstd -qdc "$d/parent.zst" >base
[[ $(grep -cx '?' base) == 20 ]]
start=$(awk 'NR==1{print $1}' "$d/parent.keys")
cut=$(awk 'NR==1{print $1}' "$d/histories")
"$p/splice" "$start" base "$cut" "$stream" parent >counts
cmp counts "$d/parent.tsv"
echo "$(tail -1 "$d/digests")  parent/1.dag" |sha256sum -c -
ln parent/1.dag parent/2.dag
mkdir alternate
ln -s "$stream" alternate/1.dag
tail -1 "$d/histories" >alternate/manifest
cp "$d/parent.keys" parent/manifest
for v in verify-dag verify-dag-bits;do
    for t in alternate parent;do
        "$w/$v" "$t" <"$t/manifest" >"$t/$v.tsv"
        cmp "$t/$v.tsv" "$d/$t.sign"
    done
done
touch VERIFIED
