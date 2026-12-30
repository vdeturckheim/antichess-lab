#!/usr/bin/env bash
# The d5 shared-owner reference and the imported-proof marker both use
# 65535. Reserve a distinct reference tag before enabling both paths.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../../../.." && pwd)}
w=$(realpath "$1")
src=$(realpath "$2")
dest=$(realpath -m "$3")
mkdir "$dest"
sed 's/static constexpr U ref=0xffff;/static constexpr U ref=0xfffe;/' "$src/profile.inc" >"$dest/profile.inc"
sed -e 's/search.visit(1, Board(root.board), infinity, infinity, 0);/searchWithLibrary(search, Board(root.board), key);/' "$src/shared.cpp" >"$dest/shared.cpp"
grep -q 'static constexpr U ref=0xfffe' "$dest/profile.inc"
grep -q 'searchWithLibrary(search' "$dest/shared.cpp"
"${CXX:-g++}" -std=c++23 -O3 -march=native -DHARD_SEED -I"$repo" -I"$repo/bench/hard-search" -I"$dest" "$dest/shared.cpp" -o "$dest/split"
unset D5_NO_SHARE
key=$(cat "$p/root")g5d2e1d2d7c6a1a2c6b6
zstd -qdc "$p/proofs.zst" |awk -v k="$key" 'index($1,k)==1 && length($1)==length(k)+4' >"$dest/seeds"
test "$(wc -l <"$dest/seeds")" -eq 22
"$w/pack" black 17 150000 "$dest/pool" <"$dest/seeds"
WITNESS_POOL="$dest/pool" WITNESS_LOG="$dest/log" \
    "$dest/split" "$key" black 500000 16 4 1 "$dest/gaps" >"$dest/kept"
"$w/check" <"$dest/kept" >"$dest/sign"
"$w/bits" <"$dest/kept" |cmp - "$dest/sign"
awk '$4<1 {exit 1} END{if(NR!=1)exit 1}' "$dest/log"
cat "$dest/log"
printf '%s\n' "${key}f1h3" |cmp - "$dest/gaps"
test "$(wc -l <"$dest/sign")" -eq 22
"$src/split" "$key" black 500000 16 4 1 "$dest/plain-gaps" >"$dest/plain"
"$w/check" <"$dest/plain" >"$dest/plain-sign"
"$w/bits" <"$dest/plain" |cmp - "$dest/plain-sign"
wc -l "$dest/sign" "$dest/plain-sign"
