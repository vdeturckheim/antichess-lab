#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export LC_ALL=C CARGO_BUILD_JOBS=1
out=${OUT:-../../build/neural-draw}
mkdir -p "$out"
out=$(realpath "$out")
# Use V3's exact data preparation in a subshell, stopping before compilation.
(
    cd ../neural-six
    export OUT="$out"
    sed -e '/^cd /d' -e '/^sha256sum </q' run.sh >"$out/prepare.sh"
    echo 'cmp sample.sha256 "$out/sample.sha256"' >>"$out/prepare.sh"
    echo 'mv "$tmp/train.tsv" "$out/train.tsv"' >>"$out/prepare.sh"
    bash "$out/prepare.sh"
)
trap 'rm -f "$out/train.tsv"' EXIT
pilot=$(realpath ../neural)
# Generate the same trainer as V3 with the draw gradient multiplied by three.
sed -e 's/measure(material?"material":"full",/measure(experiment,/' \
    -e 's/d\[y\]-=1;/d[y]-=1; if(y==1) for(auto\& z:d)z*=3.f;/' \
    -e '/^int main(/,$d' "$pilot/train.cpp" >"$out/trainer.hpp"
grep -q 'z\*=3.f' "$out/trainer.hpp"
# Keep only the arm with exact six-piece examples.
sed 's/{"repeat","added"}/{"added"}/;s/+"-"+name+".txt"/+"-draw.txt"/' \
    ../neural-six/fit.cpp >"$out/fit.cpp"
compile() {
    "${CXX:-c++}" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" -I"$out" -I"$pilot" "$1" -o "$2"
}
compile "$out/fit.cpp" "$out/fit"
for fold in rook other; do
    "$out/fit" "$fold" "$out" <"$out/train.tsv" >"$out/$fold.csv" 2>"$out/$fold.log"
done
compile evaluate.cpp "$out/evaluate"
awk '$1==4' "$out/train.tsv" | "$out/evaluate" ../neural-six "$out" >"$out/results.csv"
bash check.sh "$out"
grep '^all,' "$out/results.csv"
