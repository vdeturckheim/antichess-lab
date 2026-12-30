#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
touch history pressure special
k=xc2c4b7b5c4b5d7d6b5b6a7b6
printf '17\t20\t%s\t%sd1c2\n' "$k" "$k" >gates
rank(){
    awk -v spread="$1" -v wave="$2" -f "$p/queue.awk" history pressure gates special |
        sort -k1,1g -k2,2 -k3,3 >rank
    awk 'NF!=5 || $5!=17{exit 1}' rank
}
rank 0 1
[[ $(wc -l <rank) == 2 ]]
rank 1 1
[[ $(wc -l <rank) == 4 ]]
[[ $(awk 'NR==1{print $2,$3}' rank) == "${k}d1c2 black" ]]
printf '%s\twhite\n' "$k" >special
rank 1 1
[[ $(awk 'NR==1{print $2,$3}' rank) == "$k white" ]]
: >gates
rank 1 1
test ! -s rank
echo 'PASS wide-group escalation and retired parent suppression'
