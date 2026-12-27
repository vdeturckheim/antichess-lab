#!/usr/bin/env bash
# Launch in a fresh benchmark directory per node. Rank zero starts first.
set -euo pipefail
: "${HOSTS:?supply four fabric IPv4 addresses in rank order}"
rank=$1
[[ $rank =~ ^[0-3]$ ]]
port=${2:-34900}
test ! -e data.csv
test ! -e job
echo "49c3483f6746129af3fb68d36671165854ce1bbd05f720b88775a7fa38727cef  tasks" | sha256sum -c -
echo 'fabric,mode,width,work_s,verified_s,wins,losses,journal_bytes,jobs_A,jobs_B,jobs_C,jobs_D,finish_A_s,finish_B_s,finish_C_s,finish_D_s,rtt_B_us,rtt_C_us,rtt_D_us,bulk_Gbps' >data.csv
for spec in tcp-fixed-64 rdma-fixed-64 tcp-pool-64 rdma-pool-64 rdma-fixed-192 tcp-fixed-192 tcp-fixed-192 rdma-fixed-192 rdma-pool-64 tcp-pool-64 rdma-fixed-64 tcp-fixed-64 tcp-solo-64 tcp-solo-192 tcp-solo-192 tcp-solo-64; do
    ((++port))
    IFS=- read -r fabric mode width <<<"$spec"
    if (( rank )); then
        [[ $mode != solo ]] || continue
        sleep 2
    fi
    mkdir merged
    timeout 110 nice -n 8 ./pool "$fabric" "$rank" "$port" "$mode" "$width" | tee -a data.csv
    if (( !rank )); then
        cat check
        cut -f1,2 verified/status.tsv >"sign$port"
        mv verified "verified$port"
    fi
    mv merged "merged$port"
done
if (( !rank )); then
    awk '$2 && seen[$1] && seen[$1]!=$2{exit 1} $2{seen[$1]=$2}' sign*
fi
