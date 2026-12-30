#!/usr/bin/env bash
# A rank is 0, 1, 2 or 3. Run against the active resident CUDA worker.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $3 =~ ^[0-3]$ ]]
w=$(realpath "$1");owner=$(realpath "$2");r=$3
here=$(cd "$(dirname "$0")" && pwd)
root=$(head -1 "$here/../others.keys"|cut -c1-65)
dest=$4
mkdir "$dest";cd "$dest";ulimit -c 0;ulimit -v 7100000
xs=(b1a3 g1e2 d2d1 d2e1 d2c3 d2d3)
echo "${root}${xs[r]}" >roots
if ((r<2));then echo "${root}${xs[r+4]}" >>roots;fi
expand(){ "$w/check" --positions <"$1"|"$w/expand"|cut -f1|sort -u; }
scout(){
 local name=$1 s=$2 budget=$3
 "$w/join" --safe <"$name" >"$name.good"
 "$w/check" --positions <"$name.good"|awk -v s="$s" '{print $0"\t"s}' >"$name.in"
 SCOUT_POLICY=counter128 SCOUT_PARENTS=0 "$w/scout" "$owner" "$w/check" "$w/bits" "gpu$name" "$budget" <"$name.in" >"$name.log"
}
expand roots >black
scout black 1 750000,3400000,13200000
awk '$5==0{print $1}' gpublack/scores.tsv >pending
expand pending >response
scout response 1 655000,3150000,9250000
awk '$5==0{print $1}' gpuresponse/scores.tsv >todo
expand todo >cuts
scout cuts -1 312000,1460000,6800000
awk 'substr($1,70,4)=="d8c7"' gpuresponse/proofs.tsv >wins
awk 'substr($1,70,4)=="d8c7"' gpuresponse/scores.tsv >requests.tsv
cmp roots "$here/rank$r/roots"
# GPU cumulative expansion counts can vary on retries. Keep both
# measurements and require the verified histories and signs to match.
cmp <(cut -f1,5 requests.tsv) <(cut -f1,5 "$here/rank$r/requests.tsv")
cmp wins <(zstd -qdc "$here/rank$r/wins.zst")
touch COMPLETE
