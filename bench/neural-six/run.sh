#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export LC_ALL=C CARGO_BUILD_JOBS=1
out=${OUT:-../../build/neural-six}
mkdir -p "$out"
out=$(realpath "$out")
cache=${ANTICHESS_TABLES:-"$out/cache"}
mkdir -p "$cache"
cache=$(realpath "$cache")
pilot=$(realpath ../neural)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/tables"
cp "$pilot"/{Cargo.lock,Cargo.toml,SHA256SUMS} "$tmp/"
cp tables.sha256 "$tmp/six.sha256"
# The sampler reads six-piece material in manifest order.
if comm -12 <(awk 'length($2)==12{print $2}' tables.sha256 | sort) \
            <(awk 'length($2)==12{print $2}' "$pilot/six.sha256" | sort) | grep .; then
    echo "pilot overlap" >&2
    exit 1
fi
sort -u "$tmp/SHA256SUMS" "$tmp/six.sha256" >"$tmp/union"
while read -r sha file; do
    [[ $file =~ ^[KQRBNP]+v[KQRBNP]+\.(s|g)tbw$ ]] || exit 1
    if [[ ! -f $cache/$file ]]; then
        sub=2-3-4-5-giveaway
        if [[ $file == *.stbw ]];then sub=2-3-4-5-pawnless
        elif (( ${#file} == 12 )); then sub=6-giveaway;fi
        curl -fsSL --retry 3 "https://tablebase.lichess.ovh/tables/antichess/$sub/$file" -o "$tmp/partial"
        echo "$sha  $tmp/partial" | sha256sum -c --quiet -
        mv "$tmp/partial" "$cache/$file"
    fi
    ln -s "$cache/$file" "$tmp/tables/$file"
done <"$tmp/union"
(cd "$tmp/tables";sha256sum -c --quiet ../union)
# Recreate the previous experiment's smaller rows before increasing the quotas.
for pass in base extended;do
    if [[ $pass == base ]]; then cp "$pilot/sample.rs" "$tmp/sample.rs"
    else sed -e 's/^            512$/            if n == 5 { 8192 } else { 512 }/' \
             -e 's/^            1024$/            32768/' "$pilot/sample.rs" >"$tmp/sample.rs"
    fi
    (cd "$tmp"; CARGO_TARGET_DIR="$out/target" cargo build --locked --release
     "$out/target/release/neural-samples" tables >"$pass.tsv")
done
(cd "$tmp"; "$out/target/release/neural-samples" tables --six >six.tsv)
(awk '$1==0' "$tmp/base.tsv";awk '$1==3' "$tmp/extended.tsv";cat "$tmp/six.tsv") >"$tmp/train.tsv"
sha256sum <"$tmp/train.tsv" >"$out/sample.sha256"
sed 's/measure(material?"material":"full",/measure(experiment,/; /^int main(/,$d' "$pilot/train.cpp" >"$tmp/trainer.hpp"
compile() {
    "${CXX:-c++}" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" -I"$tmp" -I"$pilot" "$1" -o "$2"
}
compile fit.cpp "$out/fit"
for fold in rook other; do
    "$out/fit" "$fold" "$out" <"$tmp/train.tsv" >"$out/$fold.csv" 2>"$out/$fold.log"
done
compile evaluate.cpp "$out/evaluate"
"$out/evaluate" "$out" ../neural-next/model.txt <"$tmp/six.tsv" >"$out/results.csv"
grep '^all,' "$out/results.csv"
bash check.sh "$out"
cmp sample.sha256 "$out/sample.sha256"
