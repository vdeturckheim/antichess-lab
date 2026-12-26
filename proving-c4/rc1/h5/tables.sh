#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
d=${TABLES:-../../../build/h5-wdl}
mkdir -p "$d" "$tmp/tables"
d=$(cd "$d" && pwd)
while read -r sum f; do
  material=${f%.gtbw}
  sub=2-3-4-5-giveaway
  if (( ${#material} == 7 )); then sub=6-giveaway; fi
  if [[ ! -e $d/$f ]]; then
    curl -fsSL --retry 2 "https://tablebase.lichess.ovh/tables/antichess/$sub/$f" -o "$tmp/download"
    echo "$sum  $tmp/download" | sha256sum -c -
    mv "$tmp/download" "$d/$f"
  fi
  ln -s "$d/$f" "$tmp/tables/$f"
done <SHA256SUMS
(cd "$tmp/tables" && sha256sum -c -) <SHA256SUMS
target=../../../build/h5-rust
cargo build --release --locked --manifest-path ../conditional/Cargo.toml --target-dir "$target" --bin h5-check --bin h5-search
"$target/release/h5-check" "$tmp/tables" >"$tmp/data"
diff -u table.csv "$tmp/data"
if [[ ${SEARCH:-0} == 1 ]]; then
  while IFS=$'\t' read -r file fen; do
    "$target/release/h5-search" "$tmp/tables" "$fen" >"$tmp/new"
    diff -u "$file" "$tmp/new"
  done <research.tsv
fi
