#!/usr/bin/env bash
# Cross-check archived material families against dated public observations.
set -euo pipefail
d=build/seven/data
exec 9>build/five/worker.lock
flock 9
tmp=$(mktemp -d "$d/sample.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
for pair in "$@";do
 [[ -s "$d/$pair.csv" && ! -e "$d/$pair.samples" ]] || continue
 [[ "$pair" =~ ^[NBRQK]{2}$ ]]
 for path in "$d/$pair/"*.i16.zst;do
  f=$(basename "$path" .zst)
  zstd -dq "$path" -o "$tmp/$f"
 done
 (
  cd "$tmp"
  sha256sum --check --status "../$pair.sha256"
 )
 while IFS=$'\t' read -r mat fen label rest;do
  [[ -f "$tmp/$mat.i16" ]] || continue
  line=$("${ATLAS:-target/release/atlas}" single "$tmp" "$fen")
  printf '%s\t%s\t%s\t%s\n' "$mat" "$fen" "$label" "$line"
 done <bench/seven/public.tsv >"$d/$pair.part"
 test -s "$d/$pair.part"
 mv "$d/$pair.part" "$d/$pair.samples"
 rm "$tmp"/*.i16
done
