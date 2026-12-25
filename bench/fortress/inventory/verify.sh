#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$d/target}"
cargo build --release --locked
"${CXX:-c++}" -O3 -Wall -Wextra -std=c++23 verify.cpp -o "$d/verify"
run_case() {
  local file=$1
  shift
  "$CARGO_TARGET_DIR/release/stalemate-inventory" "$@" >"$d/$file"
  # SAT can select different valid witnesses. Validate both sets.
  cut -d, -f1,2 "$file" >"$d/minima"
  cut -d, -f1,2 "$d/$file" | cmp - "$d/minima"
  "$d/verify" "$file" "$@"
  "$d/verify" "$d/$file" "$@"
}
run_case catalog.csv
run_case stacked.csv stacked
