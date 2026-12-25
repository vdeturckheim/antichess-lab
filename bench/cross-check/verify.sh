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
  --promotions) set --; name=promotions; input=bench/pawn/results/promotions.csv ;;
  --large) set --; name=large; input=bench/pawn/large/promotions.csv ;;
  --population) set --; name=population ;;
  "") set -- "$data/lines.tsv"; name=results ;;
  *) echo 'usage: bash bench/cross-check/verify.sh [--roots|--promotions|--population|--large]' >&2; exit 1 ;;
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
if [[ "$name" == promotions || "$name" == large || "$name" == population ]]; then
  [[ -s "$out/validated6.txt" ]] || {
    echo 'Run bash bench/cross-check/fetch.sh --promotions to cache 25 more files.' >&2
    exit 1
  }
  (cd "$out/tables6" && md5sum -c ../manifest6.md5 >../rechecked6.txt)
  test "$(wc -l < "$out/rechecked6.txt")" -eq 25
  if [[ "$name" == population ]]; then
    export LC_ALL=C
    "$CARGO_TARGET_DIR/release/count-promotions" "$out/tables" "$out/tables6" >"$out/bins.tmp"
    sort "$out/bins.tmp" >"$out/bins.csv"
    awk -F, 'NR>1 && (length($1)<8 || $2=="capture")' bench/pawn/results/promotions.csv |
      cut -d, -f1-4 | sort | cmp - "$out/bins.csv"
    awk -F, 'BEGIN {print "material,move,nonempty_bins,positions"}
      {k=$1 "," $2; bins[k]++; total[k]+=$4; if(!seen[$1]++) n++}
      END {if(n!=30) exit 1; for(k in bins) print k "," bins[k] "," total[k]}' "$out/bins.csv" |
      { IFS= read -r header; echo "$header"; sort; } >"$out/population.csv"
    if [[ -s "$src/population.csv" ]]; then cmp "$src/population.csv" "$out/population.csv"; fi
    exit 0
  fi
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  tar -C "$work" -xzf "$src/$name.tar.gz"
  "$CARGO_TARGET_DIR/release/check-promotions" "$out/tables" "$out/tables6" \
    "$input" "$work" "$out/$name.tsv" >"$out/$name.tmp"
  # Require exactly one prefix per requested move. Fail on every open
  # mask except the larger study's explicitly untested pushes.
  cut -f2 "$out/$name.tsv" | LC_ALL=C sort >"$out/expected.txt"
  (cd "$work"; printf '%s\n' *.uci) | LC_ALL=C sort | cmp - "$out/expected.txt"
  awk -F, -v size="$name" 'NR>1 {
    if ($4!="-" && !(size=="large" && $2=="push")) exit 1
    if ((size=="large") != (length($1)==9)) exit 1
    if(!seen[$1]++) n++
  } END {if (n!=(size=="large" ? 5 : 30)) exit 1}' "$out/$name.tmp"
  mv "$out/$name.tmp" "$out/$name.csv"
  if [[ -s "$src/$name.csv" ]]; then cmp "$src/$name.csv" "$out/$name.csv"; fi
  exit 0
fi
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
