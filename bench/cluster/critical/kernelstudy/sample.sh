#!/usr/bin/env bash
# Observe completed waves in a Kd8 lane. Include only after the next scout starts.
set -euo pipefail
label=$1 first=$2 last=$3
echo worker,wave,elapsed_s,deep_rows,deep_positive,deep_negative,deep_gpu_ms,deep_gpu_expanded,scout_positive,scout_negative
for ((i=first;i<=last;i++));do
    d=waves/$i
    [[ -e "$d/complete" && -e "$d/focus/job0000.score" ]] || break
    delta=$(awk -v i="$i" '$2~/^waves\/[0-9]+\/scout\/job0000$/{split($2,p,"/");if(p[2]==i)t=$1;if(t&&p[2]==i+1){print $1-t;exit}}' log)
    [[ -n $delta ]] || break
    rows=$(wc -l <"$d/deep")
    [[ $rows == "$(cat "$d"/focus/job????.score |wc -l)" ]]
    [[ $(wc -l <"$d/tasks") == "$(cat "$d"/scout/job????.score |wc -l)" ]]
    signs(){ awk '$5==1{w++}$5==-1{l++}END{print w+0","l+0}' "$@"; }
    gpu=$(awk -F, '$1~/^[0-9]+$/{ms+=$6;ex+=$7}END{printf "%.3f,%.0f",ms,ex}' "$d"/focus/job????.csv)
    echo "$label,$i,$delta,$rows,$(signs "$d"/focus/job????.score),$gpu,$(signs "$d"/scout/job????.score)"
done
