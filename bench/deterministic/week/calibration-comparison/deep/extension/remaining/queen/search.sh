#!/usr/bin/env bash
# Recreate one discovery rank with an existing CUDA resident service.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $3 =~ ^[0-3]$ ]] || { echo 'usage: search.sh WEEK_BIN OWNER RANK NEW_DIRECTORY' >&2;exit 2; }
w=$(realpath "$1");owner=$(realpath "$2");r=$3
deep=$(realpath "$(dirname "$0")/../../..")
repo=$(realpath "$deep/../../../../..")
mkdir "$4";cd "$4"
g=xc2c4b7b5c4b5d7d6g2g4c8g4d1c2g4e2
echo "$g" |"$w/check" --positions |"$w/expand" |cut -f1 |"$w/check" --positions |"$w/expand" |cut -f1 |sort >all
test "$(wc -l <all)" == 69
awk -v r="$r" '(NR-1)%4==r' all >pending
export SCOUT_PARENTS=0
mkdir public
search(){
    local label=$1
    export SCOUT_POLICY=$2 SCOUT_GROUP=$3
    "$w/check" --positions <pending |awk '{print $0"\t1"}' >input
    /usr/bin/time -f "$label %e %M %x" -o timer "$w/scout" "$owner" "$w/check" "$w/bits" "$label" "$4" <input >"$label.log"
    cat timer >>public/wall
    for f in scores rounds trace;do
        awk -v n="$label" '$1!="round"{print n"\t"$0}' "$label/$f.tsv" >>"public/$f.tsv"
    done
    cat "$label/proofs.tsv" >>trees
    awk '$5==0{print $1}' "$label/scores.tsv" >pending
}
search scores counter128 1 127000,766000,2560000
for p in counter128 material128 bands128 negamax128;do
    search "$p" "$p" 0 12000000
done
search last counter128 0 43000000,96000000
awk -f "$deep/patch.awk" "$deep/../trace.cpp" >trace.cpp
c++ -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" -I"$w/jobs" trace.cpp -o trace
awk '{print $1,14100000,16,4,0}' pending >in
/usr/bin/time -o public/timing -f '%e %U %M' nice -n16 ./trace public/raw <in >cpu 2>public/paths
cat cpu >>trees
"$w/check" <trees >checked
"$w/bits" <trees |cmp - checked
zstd -q -11 -c trees >public/trees.zst
touch DONE
