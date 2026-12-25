#!/usr/bin/env bash
# Enumerate only the targeted material families. Use JOBS for CPU concurrency.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export LC_ALL=C
src=bench/pawn/captures
d=build/cross-check
export CARGO_TARGET_DIR="$d/target"
export candidates="$d/candidates"
mkdir -p "$candidates"
for suffix in "" 6; do
  (cd "$d/tables$suffix"; md5sum -c "../manifest$suffix.md5" >/dev/null)
done
(cd "$d/mixed"; md5sum -c ../mixed.md5 >/dev/null)
cargo build --release --locked --manifest-path "$src/Cargo.toml" --bin search-mixed --bin pair-prefix
groups="NNBK NBBK NBKK NNKK NNNK KKKK KKKQ KKKR KKKN KKKB NNNN NNNB NNNR NNNQ BBBB BBBK BBBR BBBQ BBBN BBKK NNBB"
printf '%s\n' $groups | xargs -P "${JOBS:-1}" -n 1 bash -c '
set -eu
d=build/cross-check
"$d/target/release/search-mixed" "$d" "$1" >"$candidates/$1.tmp" 2>"$candidates/$1.log"
mv "$candidates/$1.tmp" "$candidates/$1.csv"' _
for t in $groups; do cat "$candidates/$t.csv";done |sort -u |
  "$d/target/release/pair-prefix" "$d" >"$d/combined.txt"
# Target the last two gaps directly. Only these surviving roles require
# the final ten six-piece tables.
"$d/target/release/search-mixed" "$d" BBBN RK NBRQ,RK >"$d/last1.csv"
"$d/target/release/search-mixed" "$d" BBNR K NBQ,BRK >"$d/last2.csv"
cat "$d/last1.csv" "$d/last2.csv" | "$d/target/release/pair-prefix" "$d" >>"$d/combined.txt"
echo "mask_a,mask_b,left_wins,right_wins,fen" >"$d/mixed.csv"
grep , "$d/combined.txt" >>"$d/mixed.csv"
grep -v , "$d/combined.txt" >"$d/mixed.uci"
cmp "$src/mixed.csv" "$d/mixed.csv"
gzip -dc "$src/mixed.uci.gz" | cmp - "$d/mixed.uci"
cargo run --release --locked --manifest-path "$src/Cargo.toml" --bin pairs-five -- \
  "$d/tables" --small | cmp - "$src/small.csv"
bash "$src/ordered.sh"
