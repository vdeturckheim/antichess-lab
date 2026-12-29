#!/usr/bin/env bash
# Replay the portable trials from a fresh directory on Linux.
set -euo pipefail
export LC_ALL=C PASSES=1
unset BOOK PREVIOUS FISH HINTS
d=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$d/../.." && pwd)
out=$(realpath -m "${1:?supply a new directory}")
mkdir "$out"
cd "$out"
r=$d/results
bin=$PWD/bin
bash "$d/build.sh" "$bin"
run(){
    local name=$1 keys=$2 cap=$3 jobs=$4
    /usr/bin/time -f '%e %M' -o "$name.time" bash "$d/solve.sh" "$bin" "$keys" "$name" "$cap" "$jobs"
    cmp "$name/status.tsv" "$r/$name.tsv"
    sha256sum "$name/proofs.tsv" | cut -d' ' -f1 |cmp - <(tail -1 "$r/$name.time" |cut -d' ' -f1)
}
case ${PART:-all} in all|first|plain|guided|book) ;; *)exit 2;;esac
if [[ ${PART:-all} == all || ${PART:-all} == first ]];then
run plain "$d/openings.txt" 2000000 3
HINTS=$r/first-hints.tsv run guided "$d/openings.txt" 2000000 3
HINTS=guided/hints.tsv run frozen "$d/openings.txt" 2000000 2
fi
gzip -dc "$src"/proving-c4/d6/{A,B,C,D,holes-A,holes-D,na3-e5,a4-bg4,na3-qd7,three-replies}.tsv.gz \
    "$src/bench/cluster/critical/leverage/round2/proofs.tsv.gz" >book
{ cut -f1 book;cat "$d/d6-open.txt"; } |sort >keys
if [[ ${PART:-all} == all || ${PART:-all} == plain ]];then
run d6-plain keys 4000000 3
fi
if [[ ${PART:-all} == all || ${PART:-all} == guided ]];then
HINTS=$r/d6-hints.tsv run d6-guided keys 4000000 3
fi
if [[ ${PART:-all} == all || ${PART:-all} == book ]];then
BOOK=book run reused keys 4000000 2
cmp reused/status.tsv "$r/reused-repeat.tsv"
fi
echo PASS
