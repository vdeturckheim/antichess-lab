#!/usr/bin/env bash
# Reproduce one matched run or a matrix of dense/sparse GB10 experiments.
# Output records exactly the C/G order supplied. Lowercase selects the
# direct ray checker. Uppercase selects the standard move generator.
set -euo pipefail
src=bench/endgame-study
dir=${RACE_DIR:-build/race}
tables=${1:-build/clock-study/tables}
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-20}
mkdir -p "$dir" build/five
for name in NRQvK NRKvK NQKvK RQKvK; do
  hash=$(awk -v f="tables/$name.i16" '$2==f{print $1}' data/pawnless-4-raw.sha256)
  test "${#hash}" -eq 64
  printf '%s  %s\n' "$hash" "$tables/$name.i16" | sha256sum --check --status
done
"${NVCC:-/usr/local/cuda/bin/nvcc}" -O3 -std=c++20 -arch="${ARCH:-sm_121}" \
  -Xcompiler=-fopenmp,-mcpu=native "$src/race.cu" -o "$dir/race"
exec 9>build/five/worker.lock
echo "phase,cutoff,checker,solver,threads,rounds,solve_s,check_s,verified_s"
run() {
  local checker=legal
  if [[ $3 =~ ^[cg]+$ ]]; then checker=rays
  elif [[ ! $3 =~ ^[CG]+$ ]]; then echo 'choose either C and G or c and g' >&2;exit 1; fi
  flock 9
  "$dir/race" "$tables" "$3" "$2" | awk -v meta="$1,$2,$checker" 'NR>1{print meta "," $0}'
  flock -u 9
}
if [[ $# -ge 3 ]]; then
  run custom "$2" "$3"
else
  run pilot 0 GC
  run matched 0 CGGCCGGC
  for n in 4 8 12; do run calibration "$n" GC; done
  for n in 2 3 4; do run calibration "$n" gc; done
  run matched 2 CGGCCGGC
  run matched 2 cggccggc
  for mode in c g; do
    flock 9
    /usr/bin/time -f '%M' -o "$dir/$mode-rss-kib.txt" "$dir/race" "$tables" "$mode" 2 >"$dir/$mode-solo.csv"
    flock -u 9
  done
fi
