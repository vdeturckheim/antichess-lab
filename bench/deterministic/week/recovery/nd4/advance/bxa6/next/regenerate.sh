#!/usr/bin/env bash
# Requires the shared profile and split tool built by alternatives/d5/build.sh.
set -euo pipefail
export LC_ALL=C WDL_PIECES=0
unset D5_NO_SHARE
[[ $# == 2 ]] || { echo 'usage: regenerate.sh SHARED_DIR NEW_DIR' >&2;exit 1; }
s=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$d/../../../../../../../.." && pwd)}
mkdir "$2"
cd "$2"
cp "$s/shared.cpp" .
# Prioritize candidates with one White bishop and a restricted pawn inventory.
# The safety verifiers use no search filter.
awk '/const Bits own = b.side\[target\]/ {
    print
    print "    const Bits pawns=b.pieces[Pawn] & b.side[target];"
    print "    constexpr Bits file=0x0101010101010101ULL;"
    print "    if(__builtin_popcountll(foe)!=1 || (pawns&(file<<1)) ||"
    print "       ((pawns&(file<<5)) && (pawns&(file<<6|file<<7))))return false;"
    n++
    next
}{print}END{if(n!=1)exit 1}' "$s/profile.inc" >profile.inc
"${CXX:-g++}" -std=c++23 -O3 -march=native -I. -I"$repo" -I"$repo/bench/hard-search" "$d/pick.cpp" -o pick
while read -r key _;do
    name=${key: -4}
    ./pick "$key" >"$name.moves"
    cmp "$d/$name.moves" "$name.moves"
done < <(head -2 "$d/sign.tsv")
while read -r trial slots profile scale key _; do
    [[ $trial == trial ]] && continue
    "$s/split" "$key" black "$slots" "$profile" "$scale" 1 gaps >>trees 2>>stats
done <"$d/trials.tsv"
sort trees >sorted
zstd -qdc "$d/black.zst" |cmp - sorted
