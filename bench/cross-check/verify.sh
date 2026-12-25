#!/usr/bin/env bash
# Require the complete results by default. Pass --roots to omit line checks.
set -euo pipefail
cd "$(dirname "$0")/../.."
src=bench/cross-check
data=bench/five/results
out=build/cross-check
export CARGO_TARGET_DIR="$out/target"
unset CHECK_SUBSET
case "${1:-}" in
  --roots) set --; name=roots ;;
  "") set -- "$data/lines.tsv"; name=results ;;
  *) echo 'usage: bash bench/cross-check/verify.sh [--roots]' >&2; exit 1 ;;
esac
[[ -s "$out/validated.txt" ]] || {
  echo 'Run bash bench/cross-check/fetch.sh to populate the local cache.' >&2
  exit 1
}
(cd "$out/tables" && md5sum -c ../manifest.md5 >../rechecked.txt)
test "$(wc -l < "$out/rechecked.txt")" -eq 1260
# The tablebase library keeps a descriptor per table as probes touch new files.
if [[ $(ulimit -n) != unlimited ]] && (( $(ulimit -n) < 1536 )); then ulimit -n 1536; fi
cargo test --release --locked --manifest-path "$src/Cargo.toml"
cargo build --release --locked --manifest-path "$src/Cargo.toml"
"$CARGO_TARGET_DIR/release/check-five" "$out/tables" "$data/results.csv" \
  "$@" > "$out/$name.tmp"
mv "$out/$name.tmp" "$out/$name.csv"
if [[ -s "$src/$name.csv" ]]; then cmp "$src/$name.csv" "$out/$name.csv"; fi
awk -F, 'NR>1 {s[$5]++; reached+=$6; moves+=$7; c+=$8; b+=$9}
 END {
   print NR-1, "roots,", reached, "position visits,", moves, "legal alternatives"
   for (key in s) print key, s[key]
   print c, "cursed and", b, "blessed position visits"
 }' "$out/$name.csv"
