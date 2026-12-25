#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
while read -r key fen;do
  "$1" "$fen" "bench/results/proofs/$key.json"
done <tests/complement.tsv
bad=$(mktemp)
trap 'rm -f "$bad"' EXIT
read -r key fen <tests/complement.tsv
sed 's/"move":"...."/"move":"a1a1"/' "bench/results/proofs/$key.json" >"$bad"
if "$1" "$fen" "$bad"; then exit 1;fi
