#!/usr/bin/env bash
set -eu
mkdir -p build/open
c++ -O3 -std=c++20 tests/replies.cpp -o build/replies
build/replies >build/open/replies.tsv
build/replies 1729 >build/open/third.tsv
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -Xcompiler=-fopenmp,-mcpu=native tests/batch.cu -o build/queue
export OMP_NUM_THREADS=20
for dataset in replies third; do
 build/queue 2000000 3 cpu negamax128 even128 queue192 queuePush192 queueReserve192 <build/open/$dataset.tsv >build/open/$dataset-queue.csv
done
for dataset in replies third; do
    echo "$dataset"
    awk -F, '
    NR==1 { next }
    {
        if (length($9)!=400 || $10<0 || $10>400) exit 1
        solved=0
        for(i=1;i<=400;i++) {
            result=substr($9,i,1)
            if(result=="?") continue
            if(result !~ /^[WL]$/ || (seen[i] && seen[i]!=result)) exit 1
            seen[i]=result
            solved++
        }
        if(solved!=$5) exit 1
        if($4=="cpu") cpu=$9
        if($3>0) print $4,solved,$6,$10,($9==cpu?"same":"different")
    }
    END { if(NR!=25) exit 1 }
    ' "build/open/$dataset-queue.csv"
done
build/queue 1000000 3 cpu <build/open/third.tsv >build/open/third-half.csv
build/queue 1200000 3 cpu <build/open/third.tsv >build/open/third-time.csv
