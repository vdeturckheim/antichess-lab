#!/usr/bin/env bash
# Run after the four-piece campaign or independently. Requires a GB10 with
# ample free unified memory (reserve 95 GiB) and 18 GB of disk for all 20.
set -euo pipefail
dir=${FIVE_CLOCK_DIR:-build/clock-five}
src=bench/endgame-study
mkdir -p "$dir"/{ranks,results} build/five
# Share the GPU, CPU cores and memory with the main census, one class at a time.
exec 9>build/five/worker.lock
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-20}
nvcc=${NVCC:-/usr/local/cuda/bin/nvcc}
flags=(-std=c++20 -O3 -arch="${ARCH:-sm_121}" -Xcompiler=-mcpu=native,-fopenmp)
if [[ "${FIVE_CLOCK_REUSE:-0}" != 1 ]]; then
  "$nvcc" "${flags[@]}" bench/five/graph.cu -o "$dir/graph"
  "$nvcc" "${flags[@]}" "$src/five-clock.cu" -o "$dir/five-clock"
fi
if (($#==0)); then
  set -- NBKKvK RQKKvK NBKvKK RQKvKK \
    NNBKvK NBBKvK NBRKvK NBQKvK NRQKvK BRQKvK RRQKvK RQQKvK \
    NBKvNK NBKvBK NBKvRK NBKvQK RQKvNK RQKvBK RQKvRK RQKvQK
fi
for name in "$@"; do
  grep -Fxq "$name" bench/five/classes.txt
  flock 9
  tab="$dir/ranks/$name.i16"
  prefix="$dir/results/$name"
  if [[ ! -e "$tab" ]]; then
    "$dir/graph" "$name" "$tab.tmp" >"$prefix.raw" 2>"$prefix.graph-log" || {
      cat "$prefix.graph-log" >&2
      exit 1
    }
    sha256sum "$tab.tmp" | cut -d' ' -f1 >"$prefix.sha256"
    mv "$tab.tmp" "$tab"
  fi
  hash=$(cat "$prefix.sha256")
  printf '%s  %s\n' "$hash" "$tab" | sha256sum --check --status
  if [[ -n "${FIVE_CLOCK_EXPECTED:-}" ]]; then
    grep -Fxq "$name $hash" "$FIVE_CLOCK_EXPECTED"
  fi
  if [[ "$name" == NBKKvK ]]; then
    # Cross-check against the slower synchronous CUDA generator.
    test "$hash" == aaa53ba6f16abe084fcc249866e956f5e62dcfb3a08e66edaf35e84beefd98e4
  fi
  if [[ ! -e "$prefix.csv" ]]; then
    "$dir/five-clock" "$name" "$tab" "$prefix.moves" >"$prefix.csv.tmp" 2>"$prefix.clock-log" || {
      cat "$prefix.clock-log" >&2
      exit 1
    }
    test "$(wc -l <"$prefix.csv.tmp")" -eq 401
    mv "$prefix.csv.tmp" "$prefix.csv"
  fi
  cat "$prefix.graph-log" "$prefix.clock-log"
  flock -u 9
done
awk 'FNR!=1||NR==1' "$dir"/results/*.csv >"$dir/clocks.csv"
awk 'FNR!=1||NR==1' "$dir"/results/*.moves >"$dir/decisions.csv"
{
  echo 'material,turn,wins,draws,losses,max_plies,example_result,fen'
  cat "$dir"/results/*.raw
} >"$dir/unclocked.csv"
for x in "$dir"/results/*.sha256; do
  m=${x##*/}
  printf '%s  %s.i16\n' "$(cat "$x")" "${m%.sha256}"
done >"$dir/SHA256SUMS"
