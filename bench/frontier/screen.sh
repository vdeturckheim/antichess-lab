#!/usr/bin/env bash
# Split the same ordered inputs into independent, restartable processes.
set -euo pipefail
mode=$1 budget=$2 width=$3 workers=$4 run=$5 input=$6
dir=build/frontier/$run
mkdir -p "$dir"
if [[ -f "$dir/input.tsv" ]]; then cmp "$input" "$dir/input.tsv"; else cp "$input" "$dir/input.tsv"; fi
echo "$mode $budget $width $workers" > "$dir/settings.new"
if [[ -e "$dir/settings" ]]; then cmp "$dir/settings" "$dir/settings.new"; fi
mv "$dir/settings.new" "$dir/settings"
export OMP_PROC_BIND=false
start=$(date +%s%N)
for ((j=0;j<workers;j++));do
  (
    prefix="$dir/$j"
    if [[ -f "$prefix.done" ]];then exit 0;fi
    awk -v j="$j" -v w="$workers" '(NR-1)%w==j' "$input" >"$prefix.tsv"
    cut -f2 "$prefix.tsv" | build/antichess "$mode" prove "$budget" "$width" >"$prefix.jsonl" 2>"$prefix.log"
    test "$(wc -l <"$prefix.tsv")" -eq "$(wc -l <"$prefix.jsonl")"
    test "$(wc -l <"$prefix.tsv")" -eq "$(wc -l <"$prefix.log")"
    touch "$prefix.done"
  ) &
  pids+=("$!")
done
for pid in "${pids[@]}"; do wait "$pid";done
echo "$(( ($(date +%s%N)-start)/1000000 ))" >>"$dir/wall_ms"
echo "$run $(tail -1 "$dir/wall_ms") ms"
