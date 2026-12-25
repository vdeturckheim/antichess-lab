#!/usr/bin/env bash
# A fresh process for each configuration. First FEN warms allocation.
set -eu
ulimit -c 0
dir=build/campaign
mkdir -p "$dir"
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -Xcompiler=-fopenmp,-mcpu=native tests/reply_grid.cu -o build/reply_grid
{ head -1 tests/ladder.fen
  for trial in 1 2 3;do head -6 tests/ladder.fen;done
} >"$dir/ladder.fen"
run() {
    local output="$dir/grid-$1-$2-$3-$4-$5.csv"
    if test -s "$output";then return;fi
    echo "$(date -u +%FT%TZ) $output"
    timeout 300 build/reply_grid "$@" 20000000 <"$dir/ladder.fen" >"$output.part"
    awk -F, 'NF!=12 || ($7!="?" && ($7!="W" || !$12)){exit 1}END{if(NR!=19)exit 1}' "$output.part"
    mv "$output.part" "$output"
}
for t in 1 2 4 8 10 20; do run cpu "$t" 1 1 1; done
for policy in negamax counter;do
    for width in 32 64 128;do
        for rounds in 4 16 64;do
            for spread in 1 2;do
                for trim in 0 1;do
                    run "$policy" "$width" "$rounds" "$spread" "$trim"
                done
            done
        done
    done
done
echo "Complete $(date -u +%FT%TZ)"
