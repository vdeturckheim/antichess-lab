#!/usr/bin/env bash
# Serialize all timed stages. Completed CSVs survive an interruption.
set -eu
mkdir -p build/campaign
exec 9>build/campaign/run.lock
flock -n 9
export ENGINE=build/campaign/solver
c++ -O3 -std=c++20 tests/replies.cpp -o build/replies
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -Xcompiler=-fopenmp,-mcpu=native tests/batch.cu -o "$ENGINE"
bash bench/reply-grid.sh >build/campaign/grid.log
for stage in control scout ideas geometry queue;do
  bash bench/campaign.sh "$stage"
done
bash bench/scale.sh
bash bench/campaign.sh adaptive
bash bench/campaign.sh offers
bash bench/complement.sh
bash bench/paired.sh
echo "Complete $(date -u +%FT%TZ)"
