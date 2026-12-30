#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 1 || $# == 2 ]] || { echo 'usage: WDL=... bash replay.sh NEW_DIRECTORY [LAYER_DIRECTORY]' >&2;exit 2; }
: "${WDL:?Set WDL to absolute antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
r=$(realpath "$d/..")
week=$(realpath "$r/../../../../../../../..")
repo=$(realpath "$week/../../..")
mkdir -- "$1"
out=$(realpath "$1")
lib=${GUIDE_LIB:-}
if [[ -z $lib ]];then
    cargo build --locked --release -j1 --manifest-path "$repo/bench/cluster/leaf/Cargo.toml" --target-dir "$out/target"
    lib=$out/target/release/libleaf_guide.a
fi
lib=$(realpath "$lib")
if [[ $# == 2 ]];then
    cache=$(realpath "$2")
    for f in cut lowcut float.bin optimistic.rank top lower-pre float-pre;do
        ln -s "$cache/$f" "$out/$f"
    done
fi
cd "$out"
for file in "$d/cover.cpp" "$r/check.cpp" "$r/emit.cpp";do
    bin=$(basename "$file" .cpp)
    "${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" -I"$week" "$file" "$lib" -ldl -pthread -o "$bin"
done
key=$(cat "$r/../../root")g3g4h5g4h2h3g4h3h1h3f7g6
zstd -qdc "$r/paths.zst" >original
awk 'substr($1,239,4)!~/^h7(g7|h6)$/' original >fixed
[[ $(wc -l <fixed) == 134 ]]
for set in original short shared;do
    if [[ $set != original ]];then
        zstd -qdc "$d/$set.zst" >"$set"
    fi
    awk 'substr($1,239,4)!~/^h7(g7|h6)$/' "$set"|cmp - fixed
    ./cover count <"$set" >"$set.tsv"
    cmp "$set.tsv" "$d/$set.tsv"
    for b in 0 1;do
        for q in 0 1;do
            cp "$set" tmp
            expected=$key
            if [[ $b == 1 ]];then
                expected=${expected/b7b5c4b5c8a6b5a6c7c5d2c3/c7c5d2c3b7b5c4b5c8a6b5a6}
                sed -i 's/b7b5c4b5c8a6b5a6c7c5d2c3/c7c5d2c3b7b5c4b5c8a6b5a6/' tmp
            fi
            if [[ $q == 1 ]];then
                expected=${expected/g5e3f2e3/g5g3f2g3}
                sed -i 's/g5e3f2e3/g5g3f2g3/' tmp
            fi
            entry=$expected
            ./emit "$entry" <tmp >roundtrip 2>bits
            cmp tmp roundtrip
            ./check "$entry" <tmp >mail
            cmp bits mail
            cmp "$d/$set.stats" mail
            echo "$set $b $q $(cat mail)"
        done
    done
done
if [[ $# == 2 ]];then
    a=${key}h3h7g6h7b8c7h7g7
    b=${key}h3h7g6h7b8c7h7h6
    printf '%s\n' "${a}e3e4" "${b}c7d7" | ./cover short fixed original >short.changes 2>short.log
    printf '%s\n' "$a" "$b" | ./cover shared fixed original >shared.changes 2>shared.log
    for set in short shared;do
        cat fixed "$set.changes" | ./emit "$key" >"$set.new" 2>bits
        cmp "$set" "$set.new"
    done
fi
