#!/usr/bin/env bash
# Run bench/cross-check/fetch.sh once before using the public table cache.
set -euo pipefail
src=bench/endgame-study
ref=bench/cross-check
data=${1:-$src/results}
cache=build/cross-check
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
test -s "$cache/validated.txt"
(cd "$cache/tables" && md5sum -c ../manifest.md5 >"$tmp/checked")
test "$(wc -l <"$tmp/checked")" -eq 1260
if [[ $(ulimit -n) != unlimited ]] && (( $(ulimit -n) < 1536 )); then ulimit -n 1536; fi
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$cache/target}"
cargo build --release --locked --manifest-path "$ref/Cargo.toml" --bin check-clock
for group in five extra; do
  gzip -dc "$data/$group-clocks.csv.gz" >"$tmp/$group.csv"
done
"$CARGO_TARGET_DIR/release/check-clock" "$cache/tables" "$data" "$tmp/five.csv" "$tmp/extra.csv" >"$tmp/results.csv"
if [[ -s "$data/syzygy.csv" ]]; then diff "$tmp/results.csv" "$data/syzygy.csv"; fi
cat "$tmp/results.csv"
