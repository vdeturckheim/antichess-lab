#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C SCOUT_WIDTH=480
p=$(cd "$(dirname "$0")" && pwd)
scout=$(realpath "$1")
owner=$(realpath "$2")
check=$(realpath "$3")
audit=$(realpath "$4")
mkdir -- "$5"
cd "$5"
printf 'policy\thistory\tpn\tdn\texpansions\tsign\tbudget\n' >hard.tsv
for policy in counter128 material128 negamax128 bands128;do
    SCOUT_POLICY=$policy "$scout" "$owner" "$check" "$audit" "$policy" 2000000 <"$p/hard.keys"
    awk -v p="$policy" 'BEGIN{OFS="\t"}{print p,$1,$2,$3,$4,$5,$6}' "$policy/scores.tsv" >>hard.tsv
done
