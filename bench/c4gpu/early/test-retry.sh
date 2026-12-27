#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
p=bench/c4gpu/early
g++ -std=c++20 -O3 -ffp-contract=off "$p/rank.cpp" -o "$tmp/rank.policy"
cp "$p/retry-rank.sh" "$tmp/"
cd "$tmp"
mkdir -p waves/{1,2}/focus spare-runs
printf 'xa2a3\t8/7p/8/8/8/8/8/8 w - - 1 1\nxa2a3b2b3\t8/7p/8/8/8/8/8/8 w - - 2 1\nxb2b3\t8/7p/8/8/8/8/8/8 w - - 3 1\n' >todo.tsv
printf 'xa2a3 3 3 50 0\nxa2a3b2b3 4 4 50 0\nxb2b3 5 5 50 0\n' >estimates
printf '0.1\n0.1\n0.1\n' >jitter
echo unused >spare-runs/tried
head -1 estimates >waves/2/focus/job.score
run(){ bash retry-rank.sh 5 5 2 estimates ./todo.tsv jitter |cut -f1; }
printf 'xa2a3\nxb2b3\n' >original
run |cmp original -
cp waves/{2,1}/focus/job.score
printf 'xa2a3b2b3\nxb2b3\n' >changed
run |cmp changed -
touch retry.stop
run |cmp original -
rm retry.stop
echo xa2a3b2b3 >>spare-runs/tried
run |cmp original -
