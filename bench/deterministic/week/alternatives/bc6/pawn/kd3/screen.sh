#!/usr/bin/env bash
set -euo pipefail
[[ $# == 8 ]] || { echo "usage: screen.sh FRONTIER KEYS NEW_DIR PIECES SLOTS PROFILE SCALE HEIGHT" >&2; exit 1; }
mkdir "$3"; i=0
while read -r key;do
  ((++i))
  x=$3/$i
  while [[ ${MIN_AVAILABLE_KIB:-0} != 0 ]] && ! awk -v n="$MIN_AVAILABLE_KIB" '/MemAvailable:/ {exit !($2>n)}' /proc/meminfo; do sleep 3; done
  echo "$key" >"$x.key"
  /usr/bin/time -f '%e %M %x' -o "$x.time" "$1" "$key" "$4" "$5" "$6" "$7" "$8" "$x.gaps" >"$x.plan" 2>"$x.log"
  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$3" "$i" "$key" "$4" "$5" "$6" "$7" "$8" "$(cat "$x.log")" "$(tr ' ' '\t' <"$x.time")"
done <"$2"
