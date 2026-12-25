#!/usr/bin/env bash
# Each job starts after the supplied fixed prefix and a legal White defense.
# Perform one independent fresh search per defense and validate it locally.
set -euo pipefail
jobs=$1
slots=$2
bits=$3
scale=$4
slack=$5
index=$6
shift 6
root=$(sed -n "${index}p" tests/harder.fen)
prefix=("$@")
cores=(5 6 16 17 18 19 0 1 2 3 4 10 11 12 13 14)
if [[ -n ${CORES:-} ]]; then read -r -a cores <<< "$CORES"; fi
(( jobs>0 && jobs<=${#cores[@]} )) || exit 1
plan=build/runs/plan-$index-$slots-$bits-$scale-$slack-b${BLACK_DEPTH:-0}
mkdir -p build/runs
build/paths moves "$root" "${prefix[@]}" >"$plan.moves"
worker(){
  local id=$1 move name leaf
  while read -r move; do
    name="build/runs/$index-$slots-$bits-$scale-$slack"
    if [[ -n ${BLACK_DEPTH:-} ]]; then name="$name-b$BLACK_DEPTH"; fi
    for step in "${prefix[@]}" "$move"; do name="$name-$step"; done
    bench/hard-search/trial.sh "$index" "${cores[$id]}" "$slots" "$bits" "$scale" "$slack" "${prefix[@]}" "$move"
    if grep -Eq '^(win|loss),' "$name.csv";then
      leaf=$(build/paths fen "$root" "${prefix[@]}" "$move")
      build/replay "$leaf" "$name.json" >"$name.replay"
      diff <(cut -d, -f1-2 "$name.csv") "$name.replay"
      if grep -q '^win,' "$name.csv"; then
        echo "$name.json ${prefix[*]} $move" >"$name.row"
      fi
    fi
  done < <(awk -v id="$id" -v jobs="$jobs" '(NR-1)%jobs==id' "$plan.moves")
}
pids=()
for ((i=0;i<jobs;i++));do worker "$i" & pids+=("$!"); done
for pid in "${pids[@]}";do wait "$pid"; done
: >"$plan.tsv"
while read -r move; do
  name="build/runs/$index-$slots-$bits-$scale-$slack"
  if [[ -n ${BLACK_DEPTH:-} ]]; then name="$name-b$BLACK_DEPTH"; fi
  for step in "${prefix[@]}" "$move"; do name="$name-$step"; done
  if [[ -s "$name.row" ]];then cat "$name.row" >>"$plan.tsv";fi
done <"$plan.moves"
wc -l "$plan.moves" "$plan.tsv"
# Nested prefixes can omit earlier White defenses. Merge their manifest
# with the earlier leaves before attempting a full-root replay.
if (( ${#prefix[@]} > 3 )); then exit 0; fi
if [[ "$(wc -l <"$plan.tsv")" == "$(wc -l <"$plan.moves")" ]];then
  build/paths join "$root" <"$plan.tsv" >"$plan.join"
  build/replay "$root" "$plan.join" >"$plan.replay"
  mv "$plan.join" "$plan.json"
fi
