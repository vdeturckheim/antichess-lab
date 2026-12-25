#!/usr/bin/env bash
# GX10 layout. Run from anywhere with the extracted Atlas 2 directory.
set -euo pipefail
export LC_ALL=C
tables=$(realpath "${1:?usage: run.sh COMPACT_DIR [OUTPUT_DIR]}")
output=$(realpath -m "${2:-run-results}")
mkdir -p "$output"
cd "$(dirname "$0")"
export CUDA_HOME=${CUDA_HOME:-/usr/local/cuda}
export LD_LIBRARY_PATH="$CUDA_HOME/lib64:${LD_LIBRARY_PATH:-}"
export RUSTFLAGS='-C target-cpu=native'
(cd "$tables" && sha256sum -c - --quiet) < results/reference.sha256
mapfile -t names < <(cd "$tables" && printf '%s\n' *.tri | sed 's/\.tri$//')
[[ ${#names[@]} == 295 ]]
{
    uname -sr
    rustc --version
    "$CUDA_HOME/bin/nvcc" --version
    nvidia-smi --query-gpu=name,driver_version --format=csv
    lscpu -e=cpu,maxmhz
} > "$output/machine.txt"

# Reproduce the tuning run. The scalar, 10-thread setting below was
# selected on these five classes before running the census.
cargo build --release --locked
for config in '10 5-9,15-19' '20 0-19' '15 5-19'; do
    read -r n cpus <<< "$config"
    RAYON_NUM_THREADS=$n taskset -c "$cpus" target/release/atlas-bench "$tables" 4 cpu,simd \
        NNNvN NRvBK NQKvR BBvKK NBRvK > "$output/tune$n.csv"
done
cargo build --release --locked --features cuda
RAYON_NUM_THREADS=10 taskset -c 5-9,15-19 target/release/atlas-bench "$tables" 4 cpu,gpu "${names[@]}" > "$output/full10.csv"
RAYON_NUM_THREADS=20 taskset -c 0-19 target/release/atlas-bench "$tables" 1 cpu "${names[@]}" > "$output/control20.csv"
rustc --edition 2021 -O report.rs -o target/report
target/report "$output"
