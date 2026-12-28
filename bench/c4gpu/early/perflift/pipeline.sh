#!/usr/bin/env bash
# Generate a new d6 loop from an existing loop48. Never edit a running loop.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
[[ $1 != "$2" && ! -e $2 ]]
awk -v prologue="$p/session.inc" -v jobs="$p/batches.inc" '
  /^refresh\(\)\{/ {
    while((getline s <prologue)>0)print s
    replace=1;next
  }
  replace && /^  cp .*status.tsv/ {replace=0;refresh++}
  replace && /^  budget=\(/ {replace=0}
  replace{next}
  /^  batch 1000000 / {
    while((getline s <jobs)>0)print s
    replace=1;waves++;next
  }
  {print}
  END{if(refresh!=1||waves!=1)exit 2}
' "$1" >"$2"
bash -n "$2"
grep -Fq 'batch "${budget' "$2"
