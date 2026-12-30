#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$p/../../../../bridge/replay-runs.sh" "$w" "$p/runs" 1332 749 verified
zstd -dcq "$p/proofs.zst" >all
"$w/check" <all >sign
"$w/bits" <all |cmp - sign
cmp "$p/sign.tsv" sign
awk '$2!=1 || seen[$1]++{exit 1} {n+=$3}
    END{if(NR!=101||n!=120212)exit 1;print NR,"trees",n,"nodes"}' sign
g3=$(<"$p/../root")
a=${g3}g5d2e1d2d7c6a1a2c6b6f1h3e6e5h3c8a8c8
b=${a}e2e3
c=${b}b6a5d2c3
children(){ "$w/check" --positions |"$w/expand"|cut -f1|sort -u; }
# After 13...e5 both captures must be played.
x=${a%h3c8a8c8}
echo "$x" |children |cmp - <(echo "${x}h3c8")
echo "${x}h3c8" |children |cmp - <(echo "$a")
cut -f1 sign|sort >wins
: >found
check(){
    local k=$1 legal=$2 covered=$3
    echo "$k"|children >legal
    comm -12 legal wins >closed
    cat closed >>found
    comm -23 legal wins >open
    [[ $(wc -l <legal) == "$legal" && $(wc -l <closed) == "$covered" ]]
    echo "${k:101} $covered/$legal"
}
check "$a" 21 20
echo "${a}e2e3" |cmp - open
check "$b" 23 7
check "${b}b6a5" 21 20
echo "${c}" |cmp - open
check "${b}g8e7" 21 17
check "${c}g8e7" 25 18
check "${c}a5b4" 2 1
echo "${c}a5b4c3b4" |cmp - open
check "${c}a5b4c3b4c8d8" 24 18
sort found |cmp - wins
