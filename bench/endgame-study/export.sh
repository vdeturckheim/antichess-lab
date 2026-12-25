#!/usr/bin/env bash
# Consolidate a complete campaign into portable summaries and compressed CSV.
set -euo pipefail
export LC_ALL=C
src=bench/endgame-study
out=${3:-build/clock-results}
mkdir -p "$out"
d=$2
case "$1" in
  four)
    rustc --edition=2021 -O "$src/aggregate.rs" -o "$d/aggregate"
    "$d/aggregate" data/pawnless-4.csv "$d/clocks.csv" >"$out/four-summary.csv"
    gzip -n -9 -c "$d/clocks.csv" >"$out/four-clocks.csv.gz"
    awk 'BEGIN{OFS=",";print "material,prepare_s,gpu_and_copy_s,verify_s,total_s"}
      NF!=5{exit 1}
      {for(i=2;i<=NF;i++)sub(/^[^=]+=/,"",$i);print $0}
      END{if(NR!=295)exit 1}' "$d"/results/*.log >"$out/four-runtime.csv"
    ;;
  five)
    rustc --edition=2021 -O "$src/five-report.rs" -o "$d/report"
    "$d/report" "$d/unclocked.csv" "$d/clocks.csv" "$d/decisions.csv" >"$out/five-summary.csv"
    test "$(wc -l <"$out/five-summary.csv")" -eq 21
    gzip -n -9 -c "$d/clocks.csv" >"$out/five-clocks.csv.gz"
    gzip -n -9 -c "$d/decisions.csv" >"$out/five-decisions.csv.gz"
    cp "$d/unclocked.csv" "$out/five-unclocked.csv"
    cp "$d/SHA256SUMS" "$out/five-raw.sha256"
    awk 'BEGIN{OFS=",";print "material,men,rows,graph_bytes,residual,prepare_s,gpu_and_copy_s,verify_s,cumulative_s"}
      NF!=9{exit 1}
      {for(i=2;i<=NF;i++)sub(/^[^=]+=/,"",$i);print $0}
      END{if(NR!=40)exit 1}' "$d"/results/*.clock-log >"$out/five-runtime.csv"
    awk 'BEGIN{OFS=",";print "material,edges,build_s,rounds,gpu_s,checked,cpu_verify_s"}
      NF!=7{exit 1}
      {for(i=2;i<=NF;i++)sub(/^[^=]+=/,"",$i);print $0}
      END{if(NR!=20)exit 1}' "$d"/results/*.graph-log >"$out/five-generation.csv"
    ;;
  *) echo "usage: $0 four|five RUN_DIR [OUTPUT_DIR]" >&2;exit 1;;
esac
