#!/usr/bin/env bash
# Complete a directory of rank archives. Existing signed inputs will be
# checked by scan.cu, and newly generated ranks must match the manifest.
set -euo pipefail
dir=${1:-build/tempo-archive}
mkdir -p "$dir"
tmp=$(mktemp -d "$dir/stage.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
base=${BASE:-bench}
"${NVCC:-nvcc}" -std=c++20 -O3 -arch="${ARCH:-sm_121}" -Xcompiler=-fopenmp,-mcpu=native "$base/five/graph.cu" -o "$tmp/graph"
export FIVE_MASK=1 OMP_NUM_THREADS=${OMP_NUM_THREADS:-14}
while read -r digest name;do
  if [[ -s "$dir/$name.zst" || -s "$dir/$name" ]];then continue;fi
  "$tmp/graph" "${name%.i16}" "$tmp/$name"
  printf '%s  %s\n' "$digest" "$tmp/$name" |sha256sum -c -
  zstd -q -T3 -1 "$tmp/$name" -o "$tmp/$name.zst"
  zstd -dcq "$tmp/$name.zst" |cmp - "$tmp/$name"
  mv "$tmp/$name.zst" "$dir/"
  rm "$tmp/$name"
done <"$base/five/results/tables.sha256"
