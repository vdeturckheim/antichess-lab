#!/usr/bin/env bash
# Run after the experiments, or extract the published raw archive first.
set -euo pipefail
dir=build/pressure-study
out=build/pressure-summary
mkdir -p "$out"
batch=$(mktemp -d)
trap 'rm -rf "$batch"' EXIT
cp "$dir"/weighted-*.csv "$dir"/*.tsv "$batch/"
for file in "$batch"/*.csv; do test "$(wc -l <"$file")" -eq 45; done
cp "$dir"/bands-*.csv "$batch/"
for file in "$batch"/bands-*.csv; do test "$(wc -l <"$file")" -eq 25; done
test "$(wc -l <"$dir/results.csv")" -eq 2701
test "$(wc -l <"$dir/width.csv")" -eq 271
test "$(wc -l <"$dir/tuning.csv")" -eq 427
rustc --edition 2021 -O bench/campaign.rs -o build/report
rustc --edition 2021 -O bench/pressure-report.rs -o build/pressure-report
rustc --edition 2021 -O bench/pressure-width.rs -o build/width-report
build/report "$batch" >"$out/batch.csv"
build/pressure-report "$dir/results.csv" >"$out/single.csv"
build/width-report "$dir/width.csv" >"$out/width.csv"
for n in 15 23; do
  build/replay "$(sed -n "${n}p" "$dir/fresh.fen")" "$dir/proof$n.json"
done
(
  cd "$dir"
  COPYFILE_DISABLE=1 tar czf ../pressure-summary/raw.tar.gz \
    results.csv ladder.fen fresh.fen tuning.csv width.csv \
    hard1.log hard8.log billion1.log billion8.log \
    weighted-*.csv bands-*.csv nc3-*.log discovery-*.log *.tsv proof15.json proof23.json
)
