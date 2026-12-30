#!/usr/bin/env bash
# Fail on a dropped sibling and on a history appearing as both known and open.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
src=$(realpath "$1")
[[ -e $src/COMPLETE && -x $src/weave ]]
mkdir "$2"
cd "$2"
mkdir dropped overlap
key=$(head -n 1 "$src/baseline/signs"|cut -f1)
awk -v k="$key" '$1!=k' "$src/baseline/paths" >dropped/paths
awk -v k="$key" '$1!=k' "$src/baseline/support.tsv" >dropped/support.tsv
cp "$src/baseline/gaps" dropped/gaps
ln -s "$src/baseline/paths" overlap/paths
ln -s "$src/baseline/support.tsv" overlap/support.tsv
{ cat "$src/baseline/gaps";echo "$key"; } >overlap/gaps
for bad in dropped overlap;do
    if "$src/weave" "$bad" "$bad" >"$bad/out" 2>"$bad/error";then exit 1;fi
done
grep -q 'incomplete strategy' dropped/error
grep -q 'duplicate leaf' overlap/error
echo 'Both malformed cuts rejected.'
