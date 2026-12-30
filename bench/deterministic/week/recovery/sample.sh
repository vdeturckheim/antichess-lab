#!/usr/bin/env bash
# Sample one Linux host and its single GPU. All workloads contribute.
set -euo pipefail
export LC_ALL=C
for i in {1..61};do
    read -r _ u n s idle io ir so st _ </proc/stat
    mem=$(awk '/MemAvailable:/{print $2}' /proc/meminfo)
    read -r util clock < <(nvidia-smi --query-gpu=utilization.gpu,clocks.sm --format=csv,noheader,nounits|tr -d ',')
    echo "$(date +%s) $((u+n+s+ir+so+st)) $((idle+io)) $mem $util $clock"
    if ((i<61));then sleep 2;fi
done
