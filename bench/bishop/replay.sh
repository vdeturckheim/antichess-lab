#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
"$s/build.sh" replay
tmp=$(mktemp -d "$d/replay.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
tar -xzf "$s/proofs.tar.gz" -C "$tmp"
n=0
while IFS=$'\t' read -r file cost path; do
  [[ $path == "$root "* ]]
  p=$("$d/paths" fen "$start" $path)
  result=$("$d/check-white" "$p" "$tmp/$file")
  [[ $result == "win,$cost,"* ]] || { echo "failed $file" >&2;exit 1; }
  ((++n))
done <"$s/certificates.tsv"
echo "$n verified"
while IFS=$'\t' read -r name stats stem; do
  p=$("$d/paths" fen "$start" $stem)
  result=$("$d/check-white" "$p" "$s/$name.dag")
  [[ $result == "$stats" ]]
  echo "$name $result"
done <"$s/joined.tsv"
