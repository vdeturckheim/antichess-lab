#!/usr/bin/env bash
# Optional replacement for ./lift in an adaptive.sh single-writer directory.
# Install the unmodified lift as ./lift.base and spare.cpp as ./spare.
set -euo pipefail
work=$1
out=$2
available=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
if [[ ! -s latest.tsv || ! -s "$out/todo.tsv" || ! -x ./spare || -f spare.stop ]] ||
   (( available < 42000000 ||
      $(df -Pk . | awk 'END{print $4}') < 5000000 )); then
  exec ./lift.base "$@"
fi
mkdir -p spare-runs
run=$(mktemp -d spare-runs/round.XXXXXXXX)
touch spare-runs/tried
# Keep the small batch on busy hosts. Step down after an overrun,
# then recover gradually when the main refresh hides the extra work.
width=192
mode=bands128
if [[ -s spare.mode ]] && read -r candidate <spare.mode; then
  case $candidate in bands256|counter256) mode=$candidate;; esac
fi
if [[ -s spare-runs/timing ]]; then
  read -r _ main_ms tail_ms _ previous extra_ms < <(tail -1 spare-runs/timing)
  if [[ ${previous:-} =~ ^(64|128|192|384|576)$ ]]; then
    if (( previous >= 192 )); then
      # Add at most one serial chunk when the last replay left room.
      width=$previous
      if (( tail_ms > 750 || main_ms < extra_ms + 500 )); then
        width=$((previous > 192 ? previous-192 : 128))
      elif (( main_ms >= extra_ms + extra_ms*192/previous + 250 && previous < 576 )); then
        width=$((previous+192))
      fi
    elif (( tail_ms > 1000 )); then
      width=$((previous > 64 ? previous-64 : 64))
    elif (( tail_ms > 500 )); then
      width=$previous
    else
      width=$((previous < 192 ? previous+64 : 192))
    fi
  fi
fi
if (( available < 60000000 )); then width=64; fi
# Snapshot before lift rewrites todo. The outer loop updates latest only on return.
cp "$out/todo.tsv" "$run/todo"
extra() {
  local args=("$run/todo" latest.tsv estimates spare-runs/tried "$width")
  if [[ ! -x ./spare.fast || -e fast.stop ]] ||
     ! ./spare.fast "${args[@]}" >"$run/tasks";then
    ./spare "${args[@]}" >"$run/tasks"
  fi
  rm "$run/todo"
  [[ -s "$run/tasks" ]] || return 0
  mkdir "$run/raw" "$run/check"
  export PROOFS="$run/raw" SCORES="$run/score"
  echo "$mode" >"$run/mode"
  split -l 192 "$run/tasks" "$run/chunk."
  for part in "$run"/chunk.??; do
    (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) >= 42000000 )) || return 1
    SCORES="$part.scores" ./search 3000000 0 "$mode" <"$part" >>"$run/result"
    cat "$part.scores" >>"$run/score"
    rm "$part" "$part.scores"
  done
  # Stage hard links for a second replay. lift packs and removes its own links.
  for file in "$run"/raw/*.json;do
    [[ -f "$file" ]] || continue
    ln "$file" "$run/check/"
  done
  ./lift.base "$run/check" "$run/checked" "$run/tasks" <"$run/tasks"
  date +%s%3N >"$run/ok"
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
  if [[ ! -x ./spare.fast || -e fast.stop ]] ||
     ! ./spare.fast --open "$run/tasks" "$out/status.tsv" >"$run/open";then
    awk -F'\t' 'FILENAME==ARGV[1]{f[$1]=$2;next}
     $2==0 && ($1 in f) && f[$1]==$7 {print $1}' "$run/tasks" "$out/status.tsv" >"$run/open"
  fi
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
  echo "$run $((main-start)) $(($(date +%s%3N)-main)) $count $width $(($(cat "$run/ok")-start))" >>spare-runs/timing
fi
