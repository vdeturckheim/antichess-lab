#!/usr/bin/env bash
# Compare three fixed e-pawn settings, keeping this experiment separate.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo "usage: WDL=... bash reproduce.sh NEW_DIRECTORY" >&2;exit 2; }
: "${WDL:?Set WDL to absolute antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$d/../locked")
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
cp "$base"/{layer,runup}.cpp .
make_variant(){
    patch --quiet --batch --fuzz=0 -o "$2.cpp" "$1.cpp" <"$d/$2.cpp.diff"
}
make_variant layer lower
make_variant lower floatcut
make_variant runup high
make_variant runup lowerst
make_variant lowerst floatst
for target in layer runup high lower floatcut lowerst floatst;do
    "${CXX:-g++}" -std=c++23 -O3 -march=native -I"$week" -I"$repo" "$target.cpp" "$lib" -ldl -pthread -o "$target"
done
unset KING_ONLY BUILD_RUNUP
if [[ -z ${LAYER_CACHE:-} ]];then
    SAVE_CUT=cut ./layer tmp <"$base/test" >baseline 2>baseline.log
    cmp baseline "$base/rank.tsv"
    export CREDIT_MISS=1 BUILD_RUNUP=1
    ./runup cut optimistic.rank </dev/null 2>runup.log
    ./high cut top <"$d/e4roots" >top.out 2>high.log
    SAVE_CUT=lowcut ./lower unused </dev/null 2>lower.log
    [[ $(stat -c%s lowcut) == 520224768 ]]
    SAVE_CUT=float.bin ./floatcut unused </dev/null 2>float.log
    ./lowerst lowcut lower-pre </dev/null 2>low-pre.log
    ./floatst float.bin float-pre <"$d/high29" >mixed.out 2>mixed.log
    unset BUILD_RUNUP
else
    for f in cut optimistic.rank lowcut float.bin lower-pre float-pre;do
        [[ -s "$LAYER_CACHE/$f" ]]
        ln -s "$LAYER_CACHE/$f" "$f"
    done
    BUILD_RUNUP=1 ./high cut top <"$d/e4roots" >top.out 2>high.log
fi
./floatst float.bin float-pre <"$d/high29" >mixed-check
cmp -s "$d/mixed" mixed-check || cmp "$d/expanded" mixed-check
awk '$2=="root"' top.out >upper-roots
cmp "$d/upper-roots" upper-roots
cat mixed-check
