#!/usr/bin/env bash
# Standalone paired reduction test on one GB10 with enough shared memory.
set -euo pipefail
export LC_ALL=C
src=bench/endgame-study/tempo
base=${1:-build/seven}
out=${2:-build/tempo-measure}
mkdir -p "$out"
tmp=$(mktemp -d "$out/measure.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
for m in NNNNvB NNNNNvB NNNNNNvB NNNNNNNvB;do
  level=data
  if [[ "$m" == NNNNNNNvB ]];then level=large;fi
  zstd -dcq "$base/$level/NB/$m.i16.zst" >"$tmp/$m.i16"
  digest=$(awk -v file="$m.i16" '$2==file{print $1}' "${CENSUS:-bench/seven}"/{results,large}/tables.sha256)
  printf '%s  %s\n' "$digest" "$tmp/$m.i16" | sha256sum -c -
done
"${NVCC:-nvcc}" -std=c++20 -O3 -arch="${ARCH:-sm_121}" -Xcompiler=-fopenmp,-mcpu=native "$src/measure.cu" -o "$tmp/measure"
export OMP_NUM_THREADS=20 OMP_PROC_BIND=true OMP_PLACES=cores OMP_WAIT_POLICY=PASSIVE
"$tmp/measure" "$tmp" >"$out/measure.csv"
awk -f "$src/timings.awk" "$out/measure.csv" >"$out/timings.csv"
cat "$out/timings.csv"
