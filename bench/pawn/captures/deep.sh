#!/usr/bin/env bash
# Rebuild the two-destination follow-up. No table access without flags.
set -euo pipefail
cd "$(dirname "$0")/../../.."
src=bench/pawn/captures
out=build/cross-check
mkdir -p "$out"
rustc -O --edition 2024 "$src/geometry.rs" -o "$out/geometry"
"$out/geometry" | cmp - "$src/geometry.csv"
awk -F, -f "$src/gaps.awk" "$src/pairs.csv" "$src/five.csv" "$src/six.csv" | cmp - "$src/gaps.csv"
case "${1:-}" in
  --atlas)
    five=${2:?pass directory of 4v1 .i16.zst archives}
    family=${3:?pass directory containing 5v1 subdirectories NN NB etc.}
    # The five-piece checker will use only a prefix. Authenticate the
    # entire uncompressed files separately, including the unused bytes.
    count=0
    while read -r hash name; do
      [[ $name == ????v?.i16 ]] || continue
      test "$(zstd -dfqc "$five/$name.zst" | sha256sum | cut -d' ' -f1)" = "$hash"
      count=$((count+1))
    done <bench/five/results/tables.sha256
    test "$count" -eq 350
    rustc -O --edition 2024 "$src/atlas-five.rs" -o "$out/atlas-five"
    "$out/atlas-five" "$five" "$src/five.csv"
    count=0
    while read -r hash name; do
      [[ $name == [NBK]????v?.i16 ]] || continue
      pair=${name:0:1}${name:6:1}
      test "$(zstd -dfqc "$family/$pair/$name.zst" | sha256sum | cut -d' ' -f1)" = "$hash"
      count=$((count+1))
    done <bench/seven/results/tables.sha256
    test "$count" -eq 15
    rustc -O --edition 2024 "$src/atlas-six.rs" -o "$out/atlas-six"
    "$out/atlas-six" "$family" | cmp - "$src/six.csv"
    ;;
  --syzygy)
    (cd "$out/tables" && md5sum -c ../manifest.md5 >../deep-checks.txt)
    (cd "$out/tables6" && md5sum -c ../manifest6.md5 >../deep-checks6.txt)
    test "$(wc -l < "$out/deep-checks.txt")" -eq 1260
    test "$(wc -l < "$out/deep-checks6.txt")" -eq 25
    if [[ $(ulimit -n) != unlimited ]] && (( $(ulimit -n) < 2048 )); then ulimit -n 2048; fi
    export CARGO_TARGET_DIR="$out/target"
    cargo run --release --locked --manifest-path "$src/Cargo.toml" \
      --bin pairs-five -- "$out/tables" | cmp - "$src/five.csv"
    cargo run --release --locked --manifest-path "$src/Cargo.toml" \
      --bin six-alike -- "$out/tables" "$out/tables6" | cmp - "$src/six.csv"
    ;;
  "") ;;
  *) echo "usage: $0 [--syzygy|--atlas FIVE_DIR FAMILY_DIR]" >&2; exit 1 ;;
esac
