#!/usr/bin/env bash
# Optional replacement for ./lift in an adaptive.sh single-writer directory.
# Install the unmodified lift as ./lift.base and spare.cpp as ./spare.
set -euo pipefail
work=$1
out=$2
if [[ ! -s latest.tsv || ! -s "$out/todo.tsv" || ! -x ./spare || -f spare.stop ]] ||
   (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) < 42000000 ||
      $(df -Pk . | awk 'END{print $4}') < 5000000 )); then
  exec ./lift.base "$@"
fi
mkdir -p spare-runs
run=$(mktemp -d spare-runs/round.XXXXXXXX)
touch spare-runs/tried
# Snapshot before lift rewrites todo. The outer loop updates latest only on return.
cp "$out/todo.tsv" "$run/todo"
extra() {
  ./spare "$run/todo" latest.tsv estimates spare-runs/tried > "$run/tasks"
  rm "$run/todo"
  [[ -s "$run/tasks" ]] || return 0
  mkdir "$run/raw" "$run/check"
  export PROOFS="$run/raw" SCORES="$run/score"
  ./search 3000000 0 bands128 <"$run/tasks" >"$run/result"
  # Stage hard links for a second replay. lift packs and removes its own links.
  for file in "$run"/raw/*.json;do
    [[ -f "$file" ]] || continue
    ln "$file" "$run/check/"
  done
  ./lift.base "$run/check" "$run/checked" "$run/tasks" <"$run/tasks"
  touch "$run/ok"
}
start=$(date +%s%3N)
extra </dev/null >"$run/log" 2>&1 &
pid=$!
trap 'wait "$pid" || true' EXIT
./lift.base "$@"
main=$(date +%s%3N)
wait "$pid" || echo "extra batch failed in $run" >&2
trap - EXIT
if [[ -f "$run/ok" ]];then
  # Only import registered, still-unsolved positions. The next regular refresh
  # rechecks these certificates and any joins before using them.
  awk -F'\t' 'FILENAME==ARGV[1]{f[$1]=$2;next}
     $2==0 && ($1 in f) && f[$1]==$7 {print $1}' "$run/tasks" "$out/status.tsv" >"$run/open"
  touch "$run/imported"
  count=0
  while read -r k; do
    if [[ -f "$run/raw/$k.json" ]] && ln "$run/raw/$k.json" "$work/$k.json"; then
      echo "$k" >>"$run/imported"
      count=$((count+1))
    fi
  done <"$run/open"
  cut -f1 "$run/tasks" >>spare-runs/tried
  rm -r "$run/raw" "$run/check" "$run/checked"
  echo "$run $((main-start)) $(($(date +%s%3N)-main)) $count" >>spare-runs/timing
fi
