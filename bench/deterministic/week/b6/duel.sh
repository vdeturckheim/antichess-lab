#!/usr/bin/env bash
# Partition all unrefuted White choices, including every legal Black reply.
set -euo pipefail
umask 077
export LC_ALL=C
unset DISCOUNT ORDER_MOVE
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
rank=$2
[[ $rank =~ ^[0-3]$ ]]
mkdir "$3"
cd "$3"
export root=$PWD w
B6_BIN=$w bash "$d/verify.sh" >position
g++ -std=c++23 -O3 "$d/../../../frontier/expand.cpp" -o expand
gzip -dc "$d/refuted.tsv.gz" |cut -f1|sort >old
./expand <position |cut -f1 |sort >legal
comm -23 legal old |awk -v rank="$rank" '(NR-1)%4==rank' >mine
"$w/check" --positions <mine |./expand |cut -f1|sort >answers
awk '{print $1,"black",36600000,14,4}' mine >jobs
awk '{print $1,"white",2900000,16,4}' answers >>jobs
awk '{print $1,"black",1700000,14,6}' answers >>jobs
mkdir pieces
probe(){
    local key=$1 side=$2 cap=$3 profile=$4 scale=$5 name
    name=$root/pieces/${key:129}.$side
    "$w/jobs/split" "$key" "$side" "$cap" "$profile" "$scale" 8 "$name.open" \
        >"$name.out" 2>"$name.stats"
    awk -F'\t' -v key="$key" '$1==key' "$name.out" >"$name.proof"
    gzip -1 "$name.out" "$name.open"
}
export -f probe
xargs -n5 -P"${JOBS:-3}" bash -ec 'probe "$@"' _ <jobs
cat pieces/*.stats >raw.csv
cat pieces/*.proof |awk -F'\t' '!seen[$1]++' >direct
if [[ -s direct ]];then
    "$w/check" <direct >checked
    "$w/bits" <direct |cmp - checked
    "$w/combine" mine direct >parents
    cat direct parents |awk -F'\t' '!seen[$1]++' >combined
    "$w/check" <combined >signs
    "$w/bits" <combined |cmp - signs
    gzip -nc combined >combined.tsv.gz
else
    touch signs
fi
awk 'FILENAME==ARGV[1]{s[$1]=$2;next}
     FILENAME==ARGV[2]{k=substr($1,1,133);n[k]++;b[k]+=(s[$1]==-1);w[k]+=(s[$1]==1);next}
     {print substr($1,130),s[$1]+0,n[$1],w[$1],b[$1],n[$1]-w[$1]-b[$1]}' signs answers mine >report
cat report
touch COMPLETE
