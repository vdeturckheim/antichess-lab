#!/usr/bin/env bash
# Bash 5, GCC with C++23. All scratch files stay in a new directory.
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
b=$d/../..
mkdir -- "$1"
cd "$1"
bash "$d/make.sh" v1
bash "$d/relative.sh" v2
awk '$2==1{print $1}' "$b/results/reused.tsv" >known.keys
awk 'NR==80||NR==60||NR==63||NR==37||NR==38||NR==51||NR==61' "$b/d6-open.txt" >near.keys
awk 'NR==51||NR==60' "$b/d6-open.txt" >push.keys
bash "$d/bench.sh" known.keys sweep 4000000 B D2 D3 1 2 3 4 5 6 7 8 10
bash "$d/bench.sh" "$b/d6-open.txt" fresh 4000000 B 3
bash "$d/bench.sh" known.keys repeat 4000000 B 3
bash "$d/bench.sh" near.keys near 24000000 B 3
awk -F, 'NR>1&&$2=="B"&&!$5{print $1}' repeat/results.csv >hard
bash "$d/bench.sh" hard tune 4000000 11 12 13 14 15 16
bash "$d/bench.sh" push.keys push 80000000 B 3
bash "$d/bench.sh" known.keys adaptive 4000000 B 3 14 16
bash "$d/bench.sh" near.keys latency 4000000 B 3 14 16
grep 'f2f4g7g6$' "$b/d6-open.txt" >g6.keys
bash "$d/bench.sh" g6.keys g6 80000000 B 3
