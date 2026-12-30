#!/usr/bin/env bash
# Complete the 96M comparison, then independently test every Black
# move after each of two compulsory captures at a smaller budget.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 && $2 =~ ^[0-3]$ ]] || exit 2
d=$(cd "$(dirname "$0")/../.." && pwd)
repo=$(cd "$d/../../../../.." && pwd)
w=$(realpath "$1")
r=$2
mkdir "$3";cd "$3"
awk -f "$d/patch.awk" "$d/../trace.cpp" >trace.cpp
c++ -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" -I"$w/jobs" trace.cpp -o trace
ulimit -c 0;ulimit -v 5000000
printf '%s\n' xc2c4{a7a6,e7e6,g7g5,b7b5} |awk -v r="$r" 'NR==r+1' >root
bash "$d/batch.sh" deep root 96000000
for k in xc2c4b7b5 xe2e3b7b5;do
    echo "$k" |"$w/check" --positions |"$w/expand" |cut -f1 |"$w/check" --positions |"$w/expand" |cut -f1 |sort |awk -v r="$r" '(NR-1)%4==r' >>roots
done
test "$(wc -l <roots)" == 10
bash "$d/batch.sh" probe roots 6400000
for tag in deep probe;do
    for target in 0 1;do
        f=$tag/$target
        echo "$r $tag $target $(cat "$f.time")" >>times
        cat "$f.metrics" >>raw
        cat "$f.path" >>paths
        cat "$f.proofs" >>proofs
    done
done
bash "$d/extension/remaining/finish.sh" "$w"
