#!/usr/bin/env bash
# Verify the source trees, newly promoted White wins and all Black subgraphs.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: bash replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "${WEEK_SRC:-$d/../..}")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
root=xc2c4b7b5c4b5d7d6g2g4
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/armsprint/census/tree.cpp" -o decoder
zstd -qdc "$d/wins.zst" | ./decoder decode >wins
zstd -qdc "$d/losses.zst" >losses
zstd -qdc "$week/armsprint/census/trees.zst" | grep "^$root" | ./decoder decode >census
cat wins losses >raw
"$w/check" <raw >sources
"$w/bits" <raw | cmp - sources
awk -v root="$root" 'index($1,root)!=1 || seen[$1]++ {exit 1}' sources
# Losses here are positions with Black to move after a White capture.
# Add that White choice and independently replay one ply higher.
awk -F'\t' '{
    n=length($1)-4
    print substr($1,1,n) "\t{\"outcome\":\"win\",\"children\":[{\"move\":\"" substr($1,n+1) "\",\"proof\":" $2 "}]}"
}' losses >replies
"$w/check" <replies >refutations
"$w/bits" <replies | cmp - refutations
awk '$2!=1{exit 1}' refutations
cat census raw | awk '!seen[$1]++' >trees
bash "$d/run.sh" "$w"
for f in sources refutations signed coverage open.keys; do
    cmp "$f" "$d/$f"
done
echo "PASS, both checkers agree on all signed files."
