#!/usr/bin/env bash
# From the repository root after producing KK and NK rank archives.
set -euo pipefail
export LC_ALL=C
src=bench/endgame-study/homogeneous
base=${1:-build/seven}
out=${2:-build/clock-sharp}
mkdir -p "$out"
tmp=$(mktemp -d "$out/sharp.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
unpack() {
  local name=$1 level=data f digest
  if [[ ${#name} -eq 9 ]]; then level=large; fi
  f=$name.i16
  digest=$(awk -v file="$f" '$2==file{print $1}' bench/seven/{results,large}/tables.sha256)
  test "${#digest}" = 64
  zstd -dcq "$base/$level/${name:0:1}K/$f.zst" > "$tmp/$f"
  printf '%s  %s\n' "$digest" "$tmp/$f" | sha256sum -c - >&2
}
for f in lower sharp;do
  "${CXX:-c++}" -O3 -std=c++20 "$src/$f.cpp" -o "$tmp/$f"
done
"${NVCC:-nvcc}" -O3 -std=c++20 -arch="${ARCH:-sm_121}" -Xcompiler=-mcpu=native,-fopenmp "$src/layers.cu" -o "$tmp/layers"
unpack KKvK
unpack KKKvK
"$tmp/lower" "$tmp" >"$out/lower.csv"
rm "$tmp/KKvK.i16"
echo 'material,critical_indices,local_exceptions,audited_intervals,visits' >"$out/sharp.csv"
for name in KKKvK KKKKvK KKKKKKvK KKKKKKKvK NNNNNvK NNNNNNvK NNNNNNNvK;do
  if [[ "$name" != KKKvK ]];then unpack "$name";fi
  "$tmp/sharp" "$tmp" "$((${#name} - 2))" "${name:0:1}" >>"$out/sharp.csv"
  rm "$tmp/$name.i16"
done
unpack KKKKKvK
OMP_NUM_THREADS=${OMP_NUM_THREADS:-4} "$tmp/layers" "$tmp/KKKKKvK.i16" >"$out/layers.csv" 2>"$out/timing.csv" || { cat "$out/timing.csv" >&2; exit 1; }
rustc -O --edition=2021 "$src/sharp.rs" -o "$tmp/audit"
"$tmp/audit" "$out"
for f in lower layers sharp; do diff "$src/$f.csv" "$out/$f.csv"; done
