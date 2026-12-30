#!/usr/bin/env bash
# Convert the selected move 31 candidates into the two lists in ../rh7.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: bash recover.sh LAYER_DIRECTORY NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?Set WDL to absolute antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../../../../..")
repo=$(realpath "$week/../../..")
r=$(realpath "$d/../rh7")
cache=$(realpath "$1")
lib=$(realpath "${GUIDE_LIB:-$cache/target/release/libleaf_guide.a}")
mkdir -- "$2"
cd "$2"
for f in cut lowcut float.bin optimistic.rank top lower-pre float-pre;do
    ln -s "$cache/$f" "$f"
done
# Allow partial policy paths as input. Keep all checks on the new, full output.
sed '/^    require(popcount(s.board.side\[0\]|s.board.side\[1\])==6&&!s.quiet);$/d' "$r/emit.cpp" >fill.cpp
for src in "$d/follow.cpp" fill.cpp;do
    bin=$(basename "$src" .cpp)
    "${CXX:-g++}" -std=c++23 -O3 -march=native -I"$week" -I"$repo" "$src" "$lib" -ldl -pthread -o "$bin"
done
key=$(cat "$d/../../root")g3g4h5g4h2h3g4h3h1h3f7g6
for move in g5g4 h7h8 h7g8 h7g7 h7g6 h7h6 e5e4;do
    awk -v m="$move" -v k="$key" 'substr($1,1,4)==m{print k"h3h7g6h7b8c7"$1}' "$r/branches"
done >targets
[[ $(wc -l <targets) == 7 ]]
./follow branch <targets
for i in {1..7};do
    [[ ! -s branch$i.missing && ! -s branch$i.open ]]
done
cat branch{1..7}.plan >thin
zstd -qdc "$r/omissions.zst"|cmp - thin
cat branch{1..7}.moves|./fill "$key" >full
zstd -qdc "$r/paths.zst"|cmp - full
