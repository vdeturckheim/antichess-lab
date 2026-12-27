#!/usr/bin/env bash
# From a fresh build directory, replay a worker/trial in the recorded order.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
worker=$1 trial=$2
mapfile -t rows < <(awk -F, -v w="$worker" -v t="$trial" '$1==w && $2==t' "$p/lanes.csv")
(( ${#rows[@]} > 0 ))
IFS=, read -r _ _ wave mode _ <<<"${rows[0]}"
widths=()
for row in "${rows[@]}";do
  IFS=, read -r _ _ _ _ width _ <<<"$row"
  widths+=("$width")
done
mkdir -p waves
mkdir "waves/$wave"
gzip -dc "$p/lanes/lane-$worker-$wave.tsv.gz" >"waves/$wave/deep"
if (( trial >= 3 ));then
  exec bash "$p/bench-deep-lanes.sh" "$wave" "results-$worker-$trial" "${widths[@]}"
fi
case $mode in
  negamax) params=(10000000 80);;
  bands) params=(4000000 204);;
  counter) params=(7000000 116);;
  material) params=(15000000 52);;
esac
exec bash "$p/bench-lanes.sh" "waves/$wave/deep" "$mode" "${params[@]}" "${widths[@]}"
