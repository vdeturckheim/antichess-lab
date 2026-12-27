#!/usr/bin/env bash
# Isolated directory with scout, deep, cold, plain, gpu, search.db, server,
# request and lift. Give the reference directory containing phase.0/signs.
set -euo pipefail
id=$1
ref=$2
export OMP_NUM_THREADS=2
[[ ! -e .frontier && ! -e cold.only ]]
trap 'rm -f cold.only' EXIT
case $id in A|D)order="cold warm tt tt warm cold";;*)order="tt warm cold cold warm tt";;esac;run=0
for arm in $order;do
unset FRONTIER_TT;rm -f cold.only
if [[ $arm == tt ]];then export FRONTIER_TT=1;fi
if [[ $arm == cold ]];then touch cold.only;fi
for phase in scout deep;do
budget=1000000;mode=material128;if [[ $phase == deep ]];then budget=4000000;mode=bands128;fi
d=$phase.$run;mkdir -p "$d/trees";t=$(date +%s%N);PROOFS=$PWD/$d/trees SCORES=$PWD/$d/scores ./gpu $budget 0 $mode <$phase >"$d/csv";./lift "$d/trees" "$d/check" "$phase" <"$phase" 2>"$d/replay";u=$(date +%s%N)
awk -F'\t' '{print $1,$2}' "$d/check/status.tsv"|sort >"$d/signs";diff -U0 "$ref"/$phase.0/signs "$d/signs" >"$d/diff" || true
echo "$id,$arm,$run,$phase,$(((u-t)/1000)),$(awk '$2!=0{n++}END{print n+0}' "$d/signs"),$(tail -1 $d/csv|cut -d, -f6-8),$(wc -l <"$d/diff")"|tee -a times
done;run=$((run+1));done;rm -f cold.only;test ! -s .frontier/log
