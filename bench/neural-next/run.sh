#!/usr/bin/env bash
# Scale five-piece coverage while reusing the pilot's trainer and exact labels.
set -euo pipefail
cd "$(dirname "$0")"
export LC_ALL=C CARGO_BUILD_JOBS=1
out=${OUT:-../../build/neural-next}
mkdir -p "$out"
out=$(realpath "$out")
export ANTICHESS_TABLES=${ANTICHESS_TABLES:-"$out/cache"}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
pilot=$(realpath ../neural)
if [[ -z ${PILOT_TSV:-} ]]; then
    KEEP_SAMPLE=1 EXTRA=1 OUT="$out/pilot" bash "$pilot/run.sh"
    PILOT_TSV="$out/pilot/sample.tsv"
fi
echo "e6e6d89e1d9b91e11d1af25ad15964168ff4dab6c40013f1bccc686d4bbef41f  $PILOT_TSV" | sha256sum -c -
echo "9c48c860d34145062f9fde7ef9186ca4389a543885cb2a699412b51e988399a8  $pilot/model.txt" | sha256sum -c -
cp "$pilot"/{Cargo.lock,Cargo.toml,SHA256SUMS} "$tmp/"
mkdir "$tmp/tables"
cache=$(realpath "$ANTICHESS_TABLES")
while read -r digest file; do
    ln -s "$cache/$file" "$tmp/tables/$file"
done <"$pilot/SHA256SUMS"
(cd "$tmp/tables"; sha256sum -c --quiet ../SHA256SUMS)
# Increase the five-piece sample only. Reuse all smaller boards from the pilot.
sed 's/^            512$/            if n == 5 { 8192 } else { 512 }/' "$pilot/sample.rs" >"$tmp/sample.rs"
(cd "$tmp"; CARGO_TARGET_DIR="$out/target" cargo build --locked --release
 "$out/target/release/neural-samples" tables >extended.tsv)
awk '$1!=3 && $1!=4' "$PILOT_TSV" >"$tmp/small"
awk '$1==4' "$PILOT_TSV" >"$tmp/six"
awk '$1==3' "$tmp/extended.tsv" >"$tmp/five"
# Reuse the original optimizer without copying or modifying the tracked trainer.
sed 's/measure(material?"material":"full",/measure(experiment,/; /^int main(/,$d' "$pilot/train.cpp" >"$tmp/trainer.hpp"
compile() {
    "${CXX:-c++}" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" -I"$tmp" -I"$pilot" "$1" -o "$2"
}
compile fit.cpp "$out/fit"
compile "$pilot/audit.cpp" "$out/audit"
cat "$tmp/small" "$tmp/five" "$tmp/six" >"$tmp/all"
"$out/fit" "$out" "$pilot/model.txt" <"$tmp/all" >"$out/metrics.csv" 2>"$out/timing.log"
awk 'BEGIN{FS=OFS="\t"} $1==3{$1=0} {print}' "$tmp/all" | "$out/audit" "$out/model.txt" >"$out/calibration.csv"
compile compare.cpp "$out/compare"
"$out/compare" "$pilot/model.txt" "$out/model.txt" <"$tmp/six" >"$out/comparison.csv"
cat "$out/metrics.csv" "$out/comparison.csv"
