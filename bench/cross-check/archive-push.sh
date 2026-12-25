#!/usr/bin/env bash
# Refresh 715 push strategies and retain the 42 capture strategies.
set -euo pipefail
d=build/push
r=bench/cross-check
tmp=$(mktemp -d "$d/archive.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
tar -xzf "$r/large.tar.gz" -C "$tmp"
test "$(find "$d/proofs" -name "*.uci" |wc -l)" -eq 715
cp "$d/proofs/"*.uci "$tmp/"
cut -f2 build/cross-check/large.tsv |LC_ALL=C sort >"$d/all.txt"
test "$(wc -l < "$d/all.txt")" -eq 757
(cd "$tmp";printf '%s\n' *.uci | LC_ALL=C sort) | cmp - "$d/all.txt"
build/cross-check/target/release/check-promotions \
  build/cross-check/tables build/cross-check/tables6 \
  bench/pawn/large/promotions.csv "$tmp" "$d/all.tsv" >"$d/all.csv"
cmp "$d/all.tsv" build/cross-check/large.tsv
awk -F, 'NR>1 && $4!="-" {exit 1} END{if(NR!=297)exit 1}' "$d/all.csv"
(cd "$tmp";tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -cf - *.uci) |gzip -n >"$d/all.tar.gz"
cp "$d/all.csv" "$r/large.csv"
cp "$d/all.tar.gz" "$r/large.tar.gz"
