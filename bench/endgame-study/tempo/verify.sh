#!/usr/bin/env bash
# Offline proof replay and independent kings-against-rook regeneration.
set -euo pipefail
export LC_ALL=C
src=bench/endgame-study/tempo
published=${1:-$src}
base=${CENSUS:-bench/seven}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for prog in report switch;do
  "${CXX:-c++}" -std=c++20 -O3 "$src/$prog.cpp" -o "$tmp/$prog"
done
"${CXX:-c++}" -std=c++20 -O3 bench/seven/certs/check.cpp -o "$tmp/check"
"$tmp/report" "$published" "$base" | diff - "$published/summary.csv"
"$tmp/switch" "$tmp" | diff - "$published/switches.csv"
cp "$base/results/tables.sha256" "$tmp/ranks.sha256"
(
  cd "$tmp"
  grep -E '  K{1,4}vR\.i16$' ranks.sha256 | sha256sum -c -
)
(
  head -1 "$published/proofs.csv"
  tail -n+2 "$published/orbits.csv" | while IFS=, read -r m kind row count board rest;do
    for side in w b;do
      gzip -dc "$published/certs/$m-$row-$side.dag.gz" >"$tmp/proof.dag"
      printf '%s,%s,%s,' "$m" "$row" "$side"
      "$tmp/check" "$board $side - - 0 1" "$tmp/proof.dag"
    done
  done
) | diff - "$published/proofs.csv"
