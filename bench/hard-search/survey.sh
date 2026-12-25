#!/usr/bin/env bash
# Expand Black candidate lines into every White response. Each leaf is
# separately checkpointed. Existing verified wins skip new searches.
set -euo pipefail
if [[ $1 == leaf ]]; then
  shift
  slots=$1 bits=$2 scale=$3 slack=$4 index=$5
  shift 5
  path=$(IFS=-; echo "$*")
  if compgen -G "build/runs/$index-*-b[0-9]*-$path.row" >/dev/null; then exit 0; fi
  name="build/runs/$index-$slots-$bits-$scale-$slack-b$BLACK_DEPTH-$path"
  read -r -a cores <<< "$CORES"
  bench/hard-search/trial.sh "$index" "${cores[$WORKER]}" "$slots" "$bits" "$scale" "$slack" "$@"
  if grep -Eq '^(win|loss),' "$name.csv"; then
    root=$(sed -n "${index}p" tests/harder.fen)
    leaf=$(build/paths fen "$root" "$@")
    build/replay "$leaf" "$name.json" >"$name.replay"
    diff <(cut -d, -f1-2 "$name.csv") "$name.replay"
    if grep -q '^win,' "$name.csv"; then
      echo "$name.json $*" >"$name.row"
    fi
  fi
  exit 0
fi
export CORES=${CORES:-'5 6 7 8 9 15 16 17 18 19'}
export BLACK_DEPTH=${BLACK_DEPTH:-96}
read -r -a cores <<< "$CORES"
slots=$1 bits=$2 scale=$3 slack=$4 plan=$5
mkdir -p build/runs
work=$(mktemp)
trap 'rm -f "$work"' EXIT
while read -r index prefix; do
  [[ -z $index || $index == '#'* ]] && continue
  read -r -a moves <<< "$prefix"
  root=$(sed -n "${index}p" tests/harder.fen)
  build/paths moves "$root" "${moves[@]}" | while read -r move; do echo "$index $prefix $move";done
done <"$plan" >"$work"
awk '!seen[$0]++' "$work" | xargs -r -P "${#cores[@]}" --process-slot-var=WORKER -L1 "$0" leaf "$slots" "$bits" "$scale" "$slack"
