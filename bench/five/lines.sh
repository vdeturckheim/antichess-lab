#!/usr/bin/env bash
# Verify archived bytes and regenerate both example lines with the Rust probe.
# First argument is a directory of census metadata, second compressed shards.
set -euo pipefail
meta=$1
tables=$2
dir=${3:-build/traces}
exe=${ATLAS:-target/release/atlas}
mkdir -p "$dir"
tmp=$(mktemp -d "$dir/temp.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
for path in "$meta"/*.csv;do
 [[ -f "$path" ]] || continue
 name=$(basename "$path" .csv)
 [[ "$name" =~ ^[NBRQK]+v[NBRQK]+$ ]]
 [[ ! -s "$dir/$name.tsv" && -s "$tables/$name.i16.zst" ]] || continue
 zstd -dq "$tables/$name.i16.zst" -o "$tmp/$name.i16"
 hash=$(sha256sum "$tmp/$name.i16"|cut -d' ' -f1)
 test "$hash" = "$(cut -d' ' -f1 "$meta/$name.sha256")"
 while IFS=, read -r mat side w d l plies result fen; do
   test "$name" = "$mat"
   line=$("$exe" probe5 "$tmp" "$fen")
   [[ $line == "$mat unclocked=$result plies=$plies "* ]]
   printf '%s\t%s\t%s\t%s\n' "$name" "$side" "$fen" "$line"
 done <"$path" >"$tmp/lines"
 test "$(wc -l <"$tmp/lines")" -eq 2
 mv "$tmp/lines" "$dir/$name.tsv"
 rm "$tmp/$name.i16"
done
