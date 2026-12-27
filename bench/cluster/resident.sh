#!/usr/bin/env bash
# Use a fresh test directory and the deployed executables in its parent.
set -euo pipefail
: "${HOSTS:?four private IPv4 addresses}"
rank=$1
[[ $rank =~ ^[0-3]$ ]]
case "$2" in
    short)
        order='cold-pool-64 hot-pool-64 hot-pool-96 cold-fixed-192 cold-fixed-192 hot-pool-96 hot-pool-64 cold-pool-64'
        digest=49c3483f6746129af3fb68d36671165854ce1bbd05f720b88775a7fa38727cef
        ;;
    long)
        order='cold-pool-192 hot-pool-192 hot-pool-192 cold-pool-192'
        digest=fa2f6ec62e4f5c179c7d4b1f013921c8c2673b16ad8cf91792f1c6b886a75764
        ;;
    *) exit 1 ;;
esac
echo "$digest  tasks" | sha256sum -c -
port=${3:-35140}
export OMP_NUM_THREADS=2 PROOFS=job/trees SCORES=job/scores
test ! -e job
test ! -e data.csv
echo 'process,fabric,mode,width,work_s,verified_s,wins,losses,journal_bytes,jobs_A,jobs_B,jobs_C,jobs_D,finish_A_s,finish_B_s,finish_C_s,finish_D_s,rtt_B_us,rtt_C_us,rtt_D_us,bulk_Gbps' >data.csv
for spec in $order; do
    ((++port))
    IFS=- read -r variant mode width <<<"$spec"
    unset WARM
    if [[ $variant == hot ]];then export WARM=1;fi
    if ((rank));then sleep 2;fi
    mkdir merged
    timeout 110 nice -n 8 ./pool rdma "$rank" "$port" "$mode" "$width" |
        sed "s/^/$variant,/" | tee -a data.csv
    if ((!rank));then
        cat check
        cut -f1,2 verified/status.tsv >"sign$port"
        mv verified "verified$port"
    fi
    mv merged "merged$port"
done
if ((!rank));then
    awk '$2 && seen[$1] && seen[$1]!=$2{exit 1} $2{seen[$1]=$2}' sign*
    sha256sum sign*
fi
