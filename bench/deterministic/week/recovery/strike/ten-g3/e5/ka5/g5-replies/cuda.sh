#!/usr/bin/env bash
# Four independent CUDA policies on the thirteen unresolved histories.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0
[[ $# == 5 && $5 =~ ^[0-3]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
owner=$(realpath "$3")
mkdir "$4";cd "$4"
bash "$d/replay.sh" "$w" "$white" input
policies=(counter128 bands128 material128 negamax128)
export SCOUT_POLICY=${policies[$5]}
"$w/check" --positions <input/open|awk '$3!="w"{exit 1}{print $0"\t1"}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/run" "${CAP:-48000000}" <tasks
if [[ ! -s run/proofs.tsv ]];then
    test -e run/COMPLETE
    : >signs
    exit 0
fi
"$w/check" <run/proofs.tsv >signs
"$w/bits" <run/proofs.tsv|cmp - signs
awk 'NR==FNR{seen[$1]=1;next}!($1 in seen)||++seen[$1]>2{exit 1}' input/open signs
wc -l signs
