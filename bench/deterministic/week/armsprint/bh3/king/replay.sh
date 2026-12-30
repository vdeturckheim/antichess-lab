#!/usr/bin/env bash
# Run offline with the ordinary weekly CPU tools, the White DAG checkers
# and a C++23 compiler. No policy inference enters this test.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
g++ -O3 -std=c++23 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
a=$(head -1 "$d/../residual" |cut -c1-109)
[[ $a == *b1a3 ]]
root=${a}e8d7c6d7
moves(){ "$w/check" --positions |"$w/expand" |cut -f1 |sort; }
echo "${a}e8d7" |moves |cmp - <(echo "$root")
echo "$root" |moves >black
moves <black >legal
[[ $(wc -l <black) == 15 && $(wc -l <legal) == 130 ]]
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >small
"$w/bits" <trees |cmp - small
cmp small "$d/small"
awk '$2==1{b++} $2==-1{w++} END{if (b!=51 || w!=12 || NR!=63)exit 1}' small

# Each encoded strategy starts after the White reply, except for ...Ra8.
# The ...Ra8 stream starts after the forced recapture. All promotions have
# to be legal, and both checkers must accept each full history separately.
mkdir streams
n=0
emit(){
    local k=$1
    ((++n))
    grep -Fxq "$k" legal
    printf '%s\t1\n' "$k" >>manifest
    ln stream "streams/$n.dag"
}
for arc in "$d"/wins/*.zst;do
    name=${arc##*/}
    suffix=${name%.zst}
    key=$root$suffix
    zstd -qdc "$arc" |./ranks decode white "$key" >stream 2>>sizes
    if [[ $suffix == c8a8d7d8qa8d8 ]];then
        for promotion in q r b n k;do
            k=${root}c8a8d7d8$promotion
            echo "$k" |moves |cmp - <(echo "${k}a8d8")
            emit "$k"
        done
    else
        emit "$key"
    fi
    rm stream
done
"$v/verify" streams <manifest >signed &
pid=$!
"$v/verifybits" streams <manifest >bits
wait "$pid"
cmp signed bits
awk 'NR==FNR{if($2!=-1 || NF!=6) exit 1; ok[$1]=1;next}
    !($1 in ok){exit 1} {delete ok[$1]} END{if(length(ok)) exit 1}' signed manifest
# Count each legal White choice once. Reject a mismatch, duplicate or
# contradictory certificate. A single White win suffices at a Black move.
awk -v r="$root" -v OFS='\t' '
    FILENAME==ARGV[1]{key[$1]=1; m=substr($1,1,length(r)+4); total[m]++;next}
    !($1 in key) || used[$1]++{exit 1}
    {m=substr($1,1,length(r)+4)}
    $2==-1{ww[m]++;next}
    $2==1{bb[m]++;next}
    {exit 1}
    END{for(m in total)print substr(m,length(r)+1),total[m],bb[m]+0,ww[m]+0,total[m]-bb[m]-ww[m]}' legal small signed |sort >coverage
cmp signed "$d/signed"
cmp coverage "$d/coverage"
cat coverage
awk '$4>0{w++}END{print "Black moves refuted",w,"of",NR}' coverage
