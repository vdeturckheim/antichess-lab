#!/usr/bin/env bash
set -euo pipefail
m=bench/minimum
d=build/player
mkdir -p "$d"
c++ -std=c++23 -O3 tests/replay.cpp -o build/replay
bash "$m/replay.sh"
tar -C "$d" -xzf "$m/proofs.tar.gz"
cargo build --release --locked --manifest-path bench/pawn/captures/Cargo.toml --bin choices --bin lessons --target-dir "$d"
"$d/release/lessons" "$d" >"$d/lessons.csv" 2>"$d/lessons.pgn"
cmp "$m/lessons.csv" "$d/lessons.csv"
cmp "$m/lessons.pgn" "$d/lessons.pgn"
c++ -std=c++23 -O3 "$m/policy.cpp" -o "$d/policy"
gzip -dc "$m/trial.tsv.gz" | "$d/policy" |cmp - "$m/trial.csv"
if [[ ${1:-} == full ]];then
  "$d/release/choices" trial |cmp - <(gzip -dc "$m/trial.tsv.gz")
  "$d/release/choices" |cmp - "$m/choices.csv"
fi
