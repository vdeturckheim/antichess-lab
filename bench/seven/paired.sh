#!/usr/bin/env bash
# Verify full-table identity after timing each cold process. Use a fresh
# output directory per campaign. One exclusive worker per node.
set -euo pipefail
d=build/paired7
mkdir -p "$d" build/five
src=bench/seven
g++ -O3 -mcpu=native -std=c++20 -fopenmp "$src/cpu.cpp" -o "$d/cpu"
"${NVCC:-/usr/local/cuda/bin/nvcc}" -O3 -arch="${ARCH:-sm_121}" -std=c++20 \
  -Xcompiler=-mcpu=native,-fopenmp "$src/solve.cu" -o "$d/solve"
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-20}
export OMP_DYNAMIC=false
export OMP_PROC_BIND=spread OMP_PLACES=cores
exec 9>build/five/worker.lock
for pair in "$@";do
 [[ $pair =~ ^[NBRQK]{2}$ ]]
 for i in 1 2 3;do
  flock 9
  test "$(awk '/MemAvailable:/{print $2}' /proc/meminfo)" -gt 42000000
  test "$(df -Pk .|awk 'END{print $4}')" -gt 25000000
  t=$d/$pair-$i
  if [[ ! -s $t.ok ]];then
    tmp=$(mktemp -d "$d/run.XXXXXXXX")
    order="cpu solve"
    if [[ $i == 2 ]];then order="solve cpu";fi
    echo "$pair $i $order"
    for impl in $order;do
      mkdir "$tmp/$impl"
      /usr/bin/time -f '%e,%M' -o "$t-$impl.time" "$d/$impl" "$pair" 6 "$tmp/$impl" >"$t-$impl.csv" 2>"$t-$impl.log"
      test "$(wc -l <"$t-$impl.csv")" -eq 12
    done
    cmp "$t-cpu.csv" "$t-solve.csv"
    for file in "$tmp/cpu/"*.i16;do
      cmp "$file" "$tmp/solve/${file##*/}"
    done
    (cd "$tmp/cpu";sha256sum *.i16) >"$t.sha256"
    rm "$tmp"/{cpu,solve}/*.i16
    rmdir "$tmp"/{cpu,solve} "$tmp"
    echo "$OMP_NUM_THREADS $order" >"$t.ok"
  fi
  flock -u 9
 done
done
