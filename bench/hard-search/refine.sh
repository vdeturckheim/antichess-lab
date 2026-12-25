#!/usr/bin/env bash
# Revisit exactly those defenses missing from the previous trial. Keep
# completed wins as immutable leaves for a later root certificate.
set -euo pipefail
index=$1
previous=$2
jobs=$3
slots=$4
bits=$5
scale=$6
slack=$7
shift 7
prefix=("$@")
cores=(9 15 2 3 4 10 11 12 13 14 0 1 5 6 7 8 16 17 18 19)
if [[ -n ${CORES:-} ]]; then read -r -a cores <<< "$CORES"; fi
(( jobs>0 && jobs<=${#cores[@]} )) || exit 1
plan=build/runs/plan-$index-$slots-$bits-$scale-$slack-b${BLACK_DEPTH:-0}
prior=build/runs/plan-$index-$previous
root=$(sed -n "${index}p" tests/harder.fen)
test -f "$prior.tsv"
build/paths moves "$root" "${prefix[@]}" >"$plan.moves"
cmp "$prior.moves" "$plan.moves"
awk 'FILENAME==ARGV[1]{seen[$NF]=1;next}!seen[$1]{print}' "$prior.tsv" "$plan.moves" >"$plan.todo"
worker(){
  local id=$1 move name leaf step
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
  done < <(awk -v id="$id" -v jobs="$jobs" '(NR-1)%jobs==id' "$plan.todo")
}
pids=()
for ((i=0;i<jobs;i++));do worker "$i" & pids+=("$!"); done
for pid in "${pids[@]}";do wait "$pid"; done
cp "$prior.tsv" "$plan.tsv"
while read -r move; do
  name="build/runs/$index-$slots-$bits-$scale-$slack"
  if [[ -n ${BLACK_DEPTH:-} ]]; then name=$name-b$BLACK_DEPTH; fi
  for step in "${prefix[@]}" "$move"; do name="$name-$step"; done
  if [[ -s "$name.row" ]];then cat "$name.row" >>"$plan.tsv";fi
done <"$plan.todo"
wc -l "$plan.moves" "$plan.tsv"
# Nested prefixes can omit earlier White defenses. Merge their manifest
# with the earlier leaves before attempting a full-root replay.
if (( ${#prefix[@]} > 3 )); then exit 0; fi
if [[ "$(wc -l <"$plan.tsv")" == "$(wc -l <"$plan.moves")" ]];then
  build/paths join "$root" <"$plan.tsv" >"$plan.join"
  build/replay "$root" "$plan.join" >"$plan.replay"
  mv "$plan.join" "$plan.json"
fi
