#!/usr/bin/env bash
# Private compact DFPN probes of d6 "seedreach" tasks. No live graph writes.
set -euo pipefail
[[ $# == 5 ]] || { echo "usage: cpu-probe.sh compact d6-audit tasks slots output-dir" >&2;exit 2; }
solver=$(realpath "$1")
audit=$(realpath "$2")
tasks=$(realpath "$3")
slots=$4
[[ -x $solver && -x $audit && -s $tasks && $slots =~ ^[1-9][0-9]*$ ]]
((slots<=38000000))
mkdir "$5"
cd "$5"
cp "$tasks" tasks
bits=19
if ((slots<=3000000));then bits=17;fi
export bits slots solver
seq 1 "$(wc -l <tasks)" | nice -n 12 xargs -P4 -n1 bash -c '
  set -euo pipefail
  ulimit -v 1190000
  sed -n "$1"p tasks |cut -f2 | BLACK_DEPTH=96 timeout 35 "$solver" "$slots" "$bits" 6 0 "$1.json" >"$1.csv" 2>"$1.log"
' _
shopt -s nullglob
: >results.tsv
for path in *.json;do
    index=$(basename "$path" .json)
    printf '%s\t' "$(sed -n "$index"p tasks|cut -f1)" >>results.tsv
    cat "$path" >>results.tsv
done
if [[ -s results.tsv ]];then
    nice -n 12 "$audit" <results.tsv >audited.tsv
    test "$(wc -l <audited.tsv)" = "$(wc -l <results.tsv)"
fi
awk -F, 'FNR==1 {n++;expanded+=$3;wall+=$8;solved+=($1=="win"||$1=="loss")}
 END{print "tasks",n,"expanded",expanded,"elapsed_sum",wall,"solved",solved+0}' *.csv
