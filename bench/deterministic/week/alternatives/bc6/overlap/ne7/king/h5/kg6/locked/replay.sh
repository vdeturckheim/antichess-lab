#!/usr/bin/env bash
# Recreate both move generators independently. Table labels are trusted.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 || ( $# == 2 && $2 == --search ) ]] || { echo "usage: WDL=... bash replay.sh NEW_DIRECTORY [--search]" >&2; exit 2; }
: "${WDL:?Set WDL to absolute paths of antichess WDL directories}"
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../../../../..")
repo=$(realpath "$week/../../..")
mkdir -- "$1"
out=$(realpath "$1")
lib=${GUIDE_LIB:-}
if [[ -z $lib ]];then
    cargo build --locked --release -j1 --manifest-path "$repo/bench/cluster/leaf/Cargo.toml" --target-dir "$out/target"
    lib=$out/target/release/libleaf_guide.a
fi
lib=$(realpath "$lib")
cd "$out"
cxx=("${CXX:-g++}" -std=c++23 -O3 -march=native -I"$week" -I"$repo")
root=$(cat "$d/probe")
[[ $root == "$(cat "$d/../../root")g3g4h5g4h2h3g4h3h1h3f7g6e3e4g5g4g1e2g4h3b8c7h3h2b4d5g6h6" ]]
zstd -qdc "$d/shield.zst" >shield
for v in vb vm;do
    "${cxx[@]}" "$d/$v.cpp" "$lib" -ldl -pthread -o "$v"
    "./$v" "$root" <shield >"$v.sign"
    cmp "$d/expected" "$v.sign"
    if "./$v" "$root" </dev/null 2>/dev/null;then exit 1;fi
done
cat vb.sign
if [[ ${2:-} != --search ]];then exit 0;fi
for v in layer runup conditional;do
    "${cxx[@]}" "$d/$v.cpp" "$lib" -ldl -pthread -o "$v"
done
unset KING_ONLY CREDIT_MISS
SAVE_CUT=cut ./layer partial <"$d/test" >rank.tsv 2>layer.log
cmp "$d/rank.tsv" rank.tsv
export BUILD_RUNUP=1
for mode in first corrected upper;do
    unset KING_ONLY CREDIT_MISS
    case $mode in
      first) export KING_ONLY=1 ;;
      upper) export CREDIT_MISS=1 ;;
    esac
    ./runup cut "$mode" <"$d/checkroots" >"$mode.out" 2>"$mode.log"
    awk '$2=="root"' "$mode.out" >"$mode.roots"
    cmp "$d/$mode.roots" "$mode.roots"
done
unset KING_ONLY CREDIT_MISS
./conditional cut corrected "$root" >regenerated
cmp shield regenerated
