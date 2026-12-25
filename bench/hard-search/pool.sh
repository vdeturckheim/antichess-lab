#!/usr/bin/env bash
# Freeze only previously replayed, non-root Black wins. Accept an
# optional archived row list for reproducible membership.
set -euo pipefail
index=$1
name=$2
bits=$3
root=$(sed -n "${index}p" tests/harder.fen)
if [[ $# -gt 3 ]]; then
 cp "$4" "$name.rows"
else
 LC_ALL=C cat build/runs/"$index"-*.row |LC_ALL=C sort >"$name.rows"
fi
while read -r file moves; do
  read -r -a path <<<"$moves"
  test "${#path[@]}" -gt 0
  grep -q '^win,' "${file%.json}.replay"
  printf '%s\t%s\n' "$file" "$(build/paths fen "$root" "${path[@]}")"
done <"$name.rows" >"$name.manifest"
build/import "$bits" "$name.bin" <"$name.manifest"
