#!/usr/bin/env bash
# Verify the full strategies and reconstruct both from their component proofs.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
f3=$(realpath "$d/..")
repo=${F3_REPO:-$(realpath "$f3/../../../../../..")}
week="$repo/bench/deterministic/week"
[[ $# == 1 || ( $# == 2 && $2 == --rerun ) ]] || { echo "usage: replay.sh NEW_DIRECTORY [--rerun]" >&2;exit 1; }
mkdir -- "$1"
cd "$1"
cc=(c++ -std=c++23 -O3 -I"$repo")
for name in white-mail white-bits;do "${cc[@]}" "$f3/$name.cpp" -o "$name";done
"${cc[@]}" "$d/merge.cpp" -o merge
root=$(cat "$d/root")
base=${root:0:141}
[[ ${root:129} == f2f3b3f3g2f3h8h3g1h3e7d6f3f4c8a6 ]]
king=${base}e7d6
rook=${base}h8h3g1h3e7d6
b=${root}d2d4a6e2f1e2
kc5=${b}d6c5d4c5e6e5f4e5
e5=${b}e6e5f4e5d6e5
for file in trees king-first rook-first kc5 e5;do zstd -qdc "$d/$file.zst" >"$file";done
verify(){
    ./white-mail "$1" <"$2" >"$2.results"
    ./white-bits "$1" <"$2" |cmp - "$2.results"
    printf '%s ' "$2"
    cat "$2.results"
}
verify "$king" king-first
verify "$rook" rook-first
verify "$kc5" kc5
verify "$e5" e5
for path in "$king" "$rook" "$root";do
    ./merge "$root" kc5 e5 "$path" <trees >built
    if [[ $path == "$king" ]];then cmp king-first built
    elif [[ $path == "$rook" ]];then cmp rook-first built
    else verify "$root" built
    fi
done
# The combined strategy checks alone suffice for non-loss. Check the stronger
# finite wins for the 41 component trees separately.
bash "$week/shortcut/build.sh" bin
bin/check <trees >trees.sign
bin/bits <trees |cmp - trees.sign
cmp trees.sign "$d/trees.sign"
awk '$2!=1{exit 1}{n+=$3}END{if(NR!=41 || n!=62344)exit 1;print NR,"White wins",n,"nodes"}' trees.sign
if [[ ${2:-} == --rerun ]];then
    unset D5_NO_SHARE
    bash "$week/alternatives/d5/build.sh" bin shared
    for move in d6e7 d6d7 d6c6 d6c5 d6d5 d6e5 c7c6 c7c5;do
        bin/split "$b$move" white 5600000 13 4 7 "$move.gaps" >>generated 2>>direct.log
    done
    shared/split "${king}f3f4" white 25700000 14 4 4 gap >>generated 2>shared.log
    cmp generated trees
    cmp gap <(echo "${king}f3f4h8h3g1h3c8a6d2d4")
    if [[ -n ${WDL:-} ]];then
        if [[ -z ${GUIDE_LIB:-} ]];then
            cargo build --release --locked -j2 --manifest-path "$repo/bench/cluster/leaf/Cargo.toml" --target-dir "$PWD/target"
            GUIDE_LIB="$PWD/target/release/libleaf_guide.a"
        fi
        "${cc[@]}" "$d/guide.cpp" "$GUIDE_LIB" -ldl -pthread -o guide
        for name in kc5 e5;do
            ./guide "${!name}" >candidate
            verify "${!name}" candidate
            cmp candidate "$name"
        done
    fi
fi
