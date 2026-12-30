#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?path to native week tools}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
while read -r key side budget profile scale depth;do
  "$w/jobs/split" "$key" "$side" "$budget" "$profile" "$scale" "$depth" "$t/gaps" >"$t/output"
  test ! -s "$t/gaps"
  awk -F'\t' -v k="$key" '
     $1!=k {exit 1}
     length($1)==69 {print substr($1,1,65)"\t{\"outcome\":\"win\",\"children\":[{\"move\":\""substr($1,66)"\",\"proof\":"$2"}]}";next}
     {print}
     END{if(NR!=1)exit 1}' "$t/output" >>"$t/trees"
done <"$d/jobs"
zstd -qdc "$d/proofs.zst"|cmp - "$t/trees"
if [[ $# -ge 2 ]];then
  pilot=$(realpath "$2")
  : "${WDL:?set WDL to your local WDL and DTZ tables}"
  for move in c8a6 c8e6;do
    key="$(cat "$d/root")g8f6h1g1f6g8d8c7$move"
    zstd -qdc "$d/$move.plan.zst" >"$t/plan"
    PILOT_SIGN=1 PILOT_SIDE=white "$pilot/finish" "$key" "$t/plan" 71100000 "$t/$move"
    zstd -qdc "$d/$move.zst" |cmp - "$t/$move/1.dag"
  done
fi
