#!/usr/bin/env bash
# A third argument opts into the four resident GPU batches.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?week tools}")
mkdir "${2:?new output directory}"
out=$(realpath "$2")
dual(){
  if [[ -s "$1" ]];then
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
  fi
}
n=0
while read -r key side budget profile scale depth;do
  n=$((n+1))
  if [[ -n ${ONLY_KEY:-} && "$key" != "$ONLY_KEY" ]];then continue;fi
  "$w/jobs/split" "$key" "$side" "$budget" "$profile" "$scale" "$depth" "$out/$n.gaps" >"$out/$n.trees" 2>>"$out/cpu.csv"
  dual "$out/$n.trees"
done <"$d/cpu.jobs"
if [[ $# == 3 ]];then
  owner=$(realpath "$3")
  for round in gpu gpu2 gpu3 gpu4;do
    "$w/check" --positions <"$d/$round.keys" |awk '{print $0"\t"($3=="b"?1:-1)}' >"$out/$round.in"
    "$w/scout" "$owner" "$w/check" "$w/bits" "$out/$round" 96000,640000,4100000 <"$out/$round.in"
    dual "$out/$round/proofs.tsv"
  done
fi
