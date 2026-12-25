#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
src=bench/draw-study
out=build/draw-study
mkdir -p "$out"
"${CXX:-c++}" -std=c++20 -Wall -Wextra -O2 "$src/verify.cpp" -o "$out/verify"
gzip -dc "$src/proof.txt.gz" > "$out/checked.txt"
"$out/verify" < "$out/checked.txt"

reject() {
  awk "$1" "$out/checked.txt" > "$out/bad.txt"
  if "$out/verify" < "$out/bad.txt" 2>"$out/error.txt"; then
    echo "Accepted invalid certificate ($1)" >&2
    exit 1
  fi
  grep -q '^rejected:' "$out/error.txt"
}
reject 'NR>1'
reject 'NR==1 { print } { print }'
reject '$7==1 && !changed { $7=-1; changed=1 } { print }'
reject '$7>1 && !changed { $8="a1a1"; changed=1 } { print }'
reject '$7<0 && $7 < -1 && !changed { $7=-1; changed=1 } { print }'
reject '$7==0 && !changed { $7=-2; changed=1 } { print }'
echo 'Six modified certificates rejected'

if [[ $# -gt 0 ]]; then
  "${CXX:-c++}" -std=c++20 -O3 "$src/generate.cpp" -o "$out/generate"
  "$out/generate" "$1" > "$out/regenerated.txt"
  cmp "$out/checked.txt" "$out/regenerated.txt"
  echo 'Reproduced certificate from NBQKvQ.i16'
fi
