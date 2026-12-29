#!/usr/bin/env bash
# Bounded A/B microbenchmark on the frozen Kd8 scout prefix.
set -euo pipefail
ulimit -c 0
here=$(realpath "$(dirname "$0")")
out=$(realpath "$1")
scratch=$(mktemp -d "$out/run.XXXXXX")
cd "$scratch"
echo "Logs in $scratch" >&2
cp "$here/roots.tsv" sample.tsv
cut -f1 sample.tsv | "$out/check" --positions | cmp sample.tsv -
quiet(){
  for i in {1..120}; do
    if (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>52000000 )) &&
       (( $(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits)<5 ));then return 0; fi
    sleep .5
  done
  echo 'Insufficient free memory or GPU busy' >&2; return 1
}
echo 'mode,slots,roots,iteration,arm,kernel_ms,expanded,verified,certificate_nodes,draw_risk,overflow,outcomes' >results.csv
for split in 120:240000 30:1000000; do
  n=$(cut -d: -f1 <<<"$split")
  budget=$(cut -d: -f2 <<<"$split")
  head -n "$n" sample.tsv >subset.tsv
  for policy in bands negamax counter material;do
    quiet
    nice -n15 "$out/device" "$budget" ABABBABAAB "$policy" <subset.tsv >data.csv
    for f in proof-*.tsv;do
      cmp proof-0.tsv "$f"
      if [[ -s $f ]]; then "$out/check" <"$f" >"$f.checked";fi
    done
    cat data.csv >>results.csv
    awk -F, 'NR>2{dt[$5]+=$6}END{print $1,$2,$8,$9,dt["A"]/4,dt["B"]/4,dt["A"]/dt["B"]}' data.csv
  done
done
