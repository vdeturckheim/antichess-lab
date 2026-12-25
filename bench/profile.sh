#!/usr/bin/env bash
# Run on a GX10 with CUDA performance counter access. Supply the directory
# containing the Atlas 2 NBRvK.tri reference. See PROFILE.md for prerequisites.
set -euo pipefail
d=build/profile
mkdir -p "$d/tmp"
export TMPDIR="$PWD/$d/tmp"
export PATH="/usr/local/cuda/bin:$PATH"
head -1 tests/ladder.fen >"$d/e4"
for i in {1..11};do cat "$d/e4";done >"$d/many"
{ cat "$d/e4";for i in 1 2 3;do head -6 tests/ladder.fen;done; } >"$d/ladder"
c++ -O3 -std=c++20 tests/replies.cpp -o build/replies
build/replies 101 >"$d/101.tsv"
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -Xcompiler=-fopenmp,-mcpu=native tests/reply_grid.cu -o build/profile/grid
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -Xcompiler=-fopenmp,-mcpu=native tests/batch.cu -o build/profile/batch
for m in cpu negamax split;do
    for b in 240 48 8;do
        width=128
        if [ "$m" = cpu ];then
            if [ "$b" != 240 ];then continue;fi
            width=1
        fi
        "$d/grid" "$m" "$width" 4 1 0 20000000 "$b" <"$d/ladder" >"$d/$m-$b.csv"
    done
done
d=build/profile
echo 'mode,width,trial,expanded,stored,verified,search_us,total_us,hits' >$d/latency.csv
for cfg in dfpn/1 negamax/128 negamax/256 negamax/1024 negamax/4096 counter/256 counter/4096 adaptive/4096 negamax/2048 negamax/6144 negamax/8192 negamax/12288 negamax/16384 negamax/24576 negamax/32768;do
  build/antichess "${cfg%/*}" prove 20000000 "${cfg#*/}" <$d/many >/dev/null 2>$d/stats
  awk -v m="${cfg%/*}" -v w="${cfg#*/}" 'BEGIN{OFS=","} {if(NF!=6||$3=="verified=0")exit 1;for(i=1;i<=6;i++)sub(/^[^=]+=/,"",$i);print m,w,NR-1,$0}END{if(NR!=11)exit 1}' $d/stats >>$d/latency.csv
done
for m in negamax split;do
    nsys profile --trace=cuda --sample=none --cpuctxsw=none --force-overwrite=true -o "$d/$m" "$d/grid" "$m" 128 4 1 0 20000000 <"$d/many" >"$d/$m.log" 2>&1
    nsys stats --report cuda_gpu_kern_sum,cuda_gpu_mem_time_sum --format csv "$d/$m.nsys-rep" >"$d/$m.txt"
done
profile() {
  local name=$1
  shift
  /usr/local/cuda/bin/ncu --clock-control none --cache-control none --section SpeedOfLight --section Occupancy --section WarpStateStats --section SchedulerStats --section MemoryWorkloadAnalysis --section SourceCounters --section LaunchStats --launch-count 1 --csv --page details "$@" >"$d/$name.csv" 2>&1
}
profile grid -k regex:replies "$d/grid" negamax 128 4 1 0 20000000 <"$d/e4"
profile capped -k regex:replies "$d/grid" negamax 128 4 1 0 20000000 48 <"$d/e4"
profile slice -k regex:runReplies "$d/grid" split 128 4 1 0 20000000 <"$d/e4"
profile tickets -k regex:tickets build/antichess negamax prove 20000000 256 <"$d/e4"
profile wide -k regex:tickets build/antichess negamax prove 20000000 4096 <"$d/e4"
profile batch -k regex:batch "$d/batch" 500000 0 negamax128 <"$d/101.tsv"
profile endgame -k regex:expand bench/target/release/atlas-bench "${1:?Atlas directory}" 0 gpu NBRvK
d=build/profile
metrics=smsp__warp_issue_stalled_barrier_per_warp_active.pct,smsp__warp_issue_stalled_long_scoreboard_per_warp_active.pct,dram__throughput.avg.pct_of_peak_sustained_elapsed
for variant in full reduced split ticket; do
  case "$variant" in
    full) set -- regex:replies "$d/grid" negamax 128 4 1 0 20000000 ;;
    reduced) set -- regex:replies "$d/grid" negamax 128 4 1 0 20000000 48 ;;
    split) set -- regex:runReplies "$d/grid" split 128 4 1 0 20000000 ;;
    ticket) set -- regex:tickets build/antichess negamax prove 20000000 4096 ;;
  esac
  /usr/local/cuda/bin/ncu --clock-control none --cache-control none --metrics "$metrics" --launch-count 1 --csv -k "$@" <"$d/e4" >"$d/$variant-metrics.csv" 2>&1
done
