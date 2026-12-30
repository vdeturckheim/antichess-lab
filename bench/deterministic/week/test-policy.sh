#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C WORKERS=1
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

# The weekly controller reserves the first half of the queue for routes.
# In the rest, allow one untried child even if the day-one threshold
# has already been passed. An explicit focus retains precedence.
export WORKERS=8
: >special
p2=xc2c4b7b5c4b5d7d6b2b4e7e6
printf '17\t20\t%s\t%sd1c2\n8\t22\t%s\t%sf2f4\n8\t22\t%s\t%sa2a3\n' "$k" "$k" "$p2" "$p2" "$p2" "$p2" >gates
rank_wide(){
    awk -v spread=0 -v wave=5 -f "$p/queue.awk" history pressure gates special |
        sort -k1,1g -k2,2 -k3,3 >rank
    awk 'NF!=5{exit 1}' rank
}
rank_wide
[[ $(wc -l <rank) == 5 && $(head -1 rank) == "-50 ${p2}a2a3 black 0 8" ]]
printf '%s\twhite\n' "${p2}a2a3" >history
rank_wide
[[ $(head -1 rank) == "-50 ${p2}a2a3 black 0 8" ]]
printf '%s\tblack\n' "${p2}a2a3" >>history
rank_wide
[[ $(head -1 rank) == "-50 ${p2}f2f4 black 0 8" ]]
printf '%s\twhite\n' "$k" >special
rank_wide
[[ $(awk 'NR==1{print $2,$3}' rank) == "$k white" ]]
: >special
printf '%s\tblack\n' "${p2}f2f4" >>history
rank_wide
[[ $(head -1 rank) == "-50 ${k}d1c2 black 0 17" ]]
WORKERS=3 rank_wide
[[ $(wc -l <rank) == 4 ]]
printf '%s\tblack\n' "${k}d1c2" >>history
rank_wide
[[ $(wc -l <rank) == 4 ]]
echo 'PASS one new Black repair per wave until coverage is exhausted'
