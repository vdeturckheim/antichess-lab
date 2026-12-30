#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
echo 'rank seconds cpu_pct gpu_pct below10 at_least90 min_available_GiB mean_sm_MHz'
for f in "${1:-$p/util}"/{A,B,C,D};do
    awk -v rank="${f##*/}" '
        NF!=6||$5<0||$5>100{exit 1}
        NR==1{b=$2;a=$3;m=$4;start=$1}
        {g+=$5;c+=$6;low+=($5<10);high+=($5>=90);if($4<m)m=$4}
        END{
            if(NR!=61)exit 1
            printf "%s %d %.2f %.2f %d %d %.2f %.0f\n",
                rank,$1-start,100*($2-b)/($2+$3-a-b),g/NR,low,high,m/1048576,c/NR
        }' "$f"
done
