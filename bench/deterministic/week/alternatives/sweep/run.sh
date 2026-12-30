#!/usr/bin/env bash
# Freeze the entire set of active and alternate histories from one CPU report.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0
[[ $# == 5 && $4 =~ ^[1-9][0-9]*$ ]]
w=$(realpath "$1")
owner=$(realpath "$2")
track=$(realpath "$3")
n=$4
mkdir "$5";cd "$5"
f=("$track"/round."$n".*)
[[ ${#f[@]} == 1 && -s $f/gpu/COMPLETE ]]
cp "$f/cpu/"{gaps,variants,report} .
read -r root side _ <report
[[ $root == "${track##*/}" && ( $side == white || $side == black ) ]]
policies=(counter128 bands128 material128 negamax128)
export SCOUT_POLICY=${policies[(n-1)%4]}
awk '{print FNR*(FILENAME==ARGV[1]?1:3),$1}' gaps variants |
    sort -k1,1n -k2,2 |awk '!seen[$2]++{print $2}' >all
"$w/check" --positions <all |awk -v s="$side" '{print $0"\t"($3==substr(s,1,1)?1:-1)}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/gpu" 96000,640000,4100000 <tasks
cat gpu/COMPLETE
cat gpu/rounds.tsv
