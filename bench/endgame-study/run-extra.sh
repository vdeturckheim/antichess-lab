#!/usr/bin/env bash
# Reuse completed twenty-class outputs and cover all other classes
# reaching unclocked DTM 96 or containing a critical four-piece subset.
# --watch accepts an atomically updated list.
set -euo pipefail
list=$1
primary=${PRIMARY_CLOCK_DIR:-build/clock-five}
export FIVE_CLOCK_DIR=${FIVE_CLOCK_DIR:-build/clock-extra}
export FIVE_MASK=1
test "$primary" != "$FIVE_CLOCK_DIR"
d=$FIVE_CLOCK_DIR
src=bench/endgame-study
mkdir -p "$d"
while :; do
  count=0
  jobs=()
  while read -r name digest; do
    if [[ "$name" == "#" ]]; then count=$digest;continue;fi
    grep -Fxq "$name" bench/five/classes.txt
    if [[ -s "$primary/results/$name.csv" ]]; then
      test "$(cat "$primary/results/$name.sha256")" = "$digest"
    elif [[ -s "$d/results/$name.csv" ]]; then
      test "$(cat "$d/results/$name.sha256")" = "$digest"
    else
      jobs+=("$name")
    fi
  done < "$list"
  if ((${#jobs[@]})); then
    echo "received $count classes, scheduling ${#jobs[@]}"
    export FIVE_CLOCK_EXPECTED="$list"
    bash "$src/run-five.sh" "${jobs[@]}"
    export FIVE_CLOCK_REUSE=1
    continue
  fi
  if ((count == 875)); then echo "all qualifying classes verified"; break; fi
  if [[ "${2:-}" != --watch ]]; then
    echo "incomplete census $count/875" >&2
    exit 1
  fi
  sleep 60
done
