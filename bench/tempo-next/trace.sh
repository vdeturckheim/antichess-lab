#!/usr/bin/env bash
# Instrument a temporary copy after the per-ply CPU/GPU equality check.
set -euo pipefail
src=${CLOCK_SRC:-bench/endgame-study}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed '/prior\[ids\[i\]\] = out\[i\];/a\
      if(full) for(int id : {48397548,48397549,48398458,48398459}){\
        auto v=prior[id];\
        std::cout<<"PAIR,"<<id<<","<<99-t<<","<<int(raw[id])-1<<","<<(v.n?int(v.n)-1:0)<<","<<int(v.first)<<","<<int(v.policy)<<"\\n";\
      }
' "$src/five-clock.cu" > "$tmp/trace.cu"
grep -q 'PAIR,' "$tmp/trace.cu"
"${NVCC:-nvcc}" -arch="${ARCH:-sm_121}" -std=c++20 -O3 -I"$src" -Xcompiler=-mcpu=native,-fopenmp "$tmp/trace.cu" -o "$tmp/trace"
if [[ -s "$1/NBKvNK.i16" ]];then
  file="$1/NBKvNK.i16"
else
  file="$tmp/NBKvNK.i16"
  zstd -dcq "$1/NBKvNK.i16.zst" >"$file"
fi
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-18}
"$tmp/trace" NBKvNK "$file" >"$tmp/full.csv"
test "$(grep -c '^PAIR,' "$tmp/full.csv")" -eq 400
echo id,clock,ordinary_dtm,clocked_dtm_or_zero,first_conversion_sufficient,policy_bits
sed -n 's/^PAIR,//p' "$tmp/full.csv"
