#!/usr/bin/env bash
# Run from anywhere in a checkout. EXTRA=1 adds the larger held-out test.
set -euo pipefail
cd "$(dirname "$0")"
export LC_ALL=C
out=${OUT:-../../build/neural-pilot}
mkdir -p "$out"
out=$(realpath "$out")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cache=${ANTICHESS_TABLES:-"$out/cache"}
mkdir -p "$cache" "$tmp/tables"
cache=$(realpath "$cache")
pin() {
  while read -r sum file;do
    [[ $file =~ ^[KQRBNP]+v[KQRBNP]+\.(s|g)tbw$ ]] || exit 1
    material=${file%.*}
    sub=2-3-4-5-giveaway
    if [[ $file == *.stbw ]];then sub=2-3-4-5-pawnless
    elif (( ${#material} == 7 ));then sub=6-giveaway;fi
    if [[ ! -f $cache/$file ]];then
      curl -fsSL --retry 3 "https://tablebase.lichess.ovh/tables/antichess/$sub/$file" -o "$tmp/partial"
      echo "$sum  $tmp/partial" | sha256sum -c --quiet -
      mv "$tmp/partial" "$cache/$file"
    fi
    ln -s "$cache/$file" "$tmp/tables/$file"
  done <"$1"
  (cd "$tmp/tables";sha256sum -c --quiet -) <"$1"
}
pin SHA256SUMS
CARGO_TARGET_DIR="$out/target" cargo build --locked --release
sample="$out/target/release/neural-samples"
"$sample" "$tmp/tables" >"$tmp/sample.tsv"
if [[ ${EXTRA:-0} == 1 ]];then
  pin six.sha256
  "$sample" "$tmp/tables" --six >>"$tmp/sample.tsv"
fi
"${CXX:-c++}" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" train.cpp -o "$out/train"
"$out/train" "$out/model.txt" <"$tmp/sample.tsv" >"$out/metrics.csv" 2>"$out/timing.log"
"${CXX:-c++}" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" audit.cpp -o "$out/audit"
"$out/audit" "$out/model.txt" <"$tmp/sample.tsv" >"$out/calibration.csv"
if [[ ${KEEP_SAMPLE:-0} == 1 ]]; then cp "$tmp/sample.tsv" "$out/sample.tsv"; fi
cat "$out/metrics.csv"
