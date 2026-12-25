#!/usr/bin/env bash
# Matched proof throughput at three increasing budgets. Each run starts
# with one warmup trial. Verification and serialization are inside timing.
set -euo pipefail
d=build/match
mkdir -p "$d" build/five
exec 9>build/five/worker.lock
flock 9
export OMP_NUM_THREADS=20
"${NVCC:-/usr/local/cuda/bin/nvcc}" -std=c++20 -arch="${ARCH:-sm_121}" -O3 \
 -DBATCH_PROOF_CAP=262144 -Xcompiler=-mcpu=native,-fopenmp tests/batch.cu -o "$d/batch"
run(){
  local suite=$1 budget=$2 dst="$d/$1-$2"
  if [[ -s $dst.csv ]];then return;fi
  /usr/bin/time -f '%e %M' -o "$dst.wall" "$d/batch" "$budget" 3 \
   cpu pressure negamax128 material128 scoutMin128 scoutPressureMinMaterial128 \
   <"bench/frontier/$suite.tsv" >"$dst.tmp"
  awk -F, -v n="$(wc -l <"bench/frontier/$suite.tsv")" 'NR>1{
    if(length($9)!=n || $6<=0 || gsub(/[WL]/,"",$9)!=$5)exit 1
  } END{if(NR!=25)exit 1}' "$dst.tmp"
  mv "$dst.tmp" "$dst.csv"
}
run children 500000
run children 4000000
run branches 20000000
