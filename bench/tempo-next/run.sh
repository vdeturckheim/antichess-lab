#!/usr/bin/env bash
# From the repository root. Supply a complete signed rank archive and
# a public 2-5 man Syzygy cache as described in README.md.
set -euo pipefail
export LC_ALL=C
src=bench/tempo-next
base=${BASE:-bench}
tables=${1:-build/census}
syzygy=${2:-build/cross-check/tables}
out=${3:-build/paired-five}
mkdir -p "$out"
tmp=$(mktemp -d "$out/work.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/rows" "$tmp/crit" "$tmp/proofs"
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-14}
"${NVCC:-nvcc}" -std=c++20 -O3 -arch="${ARCH:-sm_121}" -Xcompiler=-mcpu=native,-fopenmp "$src/scan.cu" -lzstd "${CRYPTO:--l:libcrypto.so.3}" -o "$tmp/scan"
"$tmp/scan" "$tables" "$tmp/rows" < "$base/five/results/tables.sha256"
for p in critical export verify audit;do
  "${CXX:-c++}" -O3 -std=c++20 -mcpu=native -fopenmp "$src/$p.cpp" -lzstd -o "$tmp/$p"
done
awk -F, 'NR>1&&$6>=100{print $1}' "$base/five/results/results.csv" |sort -u >"$tmp/high"
(
  cat "$tmp/high"
  awk -F, '($2=="LL"&&$3>=53)||($2=="WW"&&$3>=94){print $1}' "$tmp"/rows/*.csv
) | sort -u |xargs -P6 -n1 bash -c '"$0/critical" "$1" "$2" "$0/crit" 53 94 > "$0/crit/$2.csv"' "$tmp" "$tables"
bash "$src/rust.sh" "$tmp"
"$tmp/oracle" "$syzygy" "$tmp/crit" "$tmp/high" >"$tmp/all.delta"
awk -F, '{print $1,$3,"w",$5,$6;print $1,$3,"b",$5,$7}' "$tmp"/crit/*.csv | \
  xargs -P4 -n5 bash "$src/certificate.sh" "$tmp" "$tables"
CLOCK_SRC="$base/endgame-study" bash "$src/trace.sh" "$tables" >"$tmp/trace.csv"
bash "$src/collect.sh" "$tmp" "$out"
"$tmp/lines" "$syzygy" "$out" >"$out/lines.csv"
bash "$src/verify.sh" "$out"
for file in counts spectrum changes records proofs trace lines summary;do
  diff "$src/$file.csv" "$out/$file.csv"
done
