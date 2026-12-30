#!/usr/bin/env bash
# Run as a low-priority client of an existing GB10 scout service.
set -euo pipefail
export LC_ALL=C SCOUT_POLICY=counter128 SCOUT_PARENTS=0
[[ $# == 4 && $4 =~ ^[0-3]$ ]]
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir "$3"
cd "$3"
base=$PWD
rank=$4
cap=12400000
bash "$p/keys.sh" "$w" "$rank" >keys
"$w/check" --positions <keys |awk '{print $0"\t1"}' >tasks
counts=(65 129 106 39)
[[ $(sort -u keys|wc -l) == ${counts[rank]} && $(wc -l <keys) == ${counts[rank]} ]]
if ((rank<2));then side=black;else side=white;fi
awk -v s="${side:0:1}" '$3!=s{exit 1}' tasks
check(){
    if [[ ! -s $1 ]];then : >"$1.signs";return;fi
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
    awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a)||seen[$1]++{exit 1}' "$base/keys" "$1.signs"
}
stamp(){
    check result
    awk -v t="$start" -v u="$EPOCHREALTIME" -v name="$1" -v rank="$rank" \
        '{n+=$2==1;m+=$2==-1;s+=$3}END{printf "%d\t%s\t%.6f\t%d\t%d\t%d\n",rank,name,u-t,n,m,s}' \
        result.signs >>"$base/times.tsv"
}
cpu(){
    local list=$1 dir=$2 k i pid
    local -a ids=()
    mkdir "$dir"
    for i in 0 1 2;do
        (
            while read -r k;do
                "$w/jobs/split" "$k" "$side" "$cap" 14 6 1 "$dir/$k.open" \
                    >"$dir/$k.cut" 2>"$dir/$k.log"
                awk -v k="$k" '$1==k' "$dir/$k.cut" >>"$dir/$i.rows"
                cat "$dir/$k.log" >>"$dir/$i.csv"
            done < <(awk -v i="$i" '(NR-1)%3==i' "$list")
        )&
        ids+=("$!")
    done
    for pid in "${ids[@]}";do wait "$pid";done
    for i in 0 1 2;do
        if [[ -e $dir/$i.rows ]];then
            cat "$dir/$i.rows" >>result
            cat "$dir/$i.csv" >>search.csv
        fi
    done
}
trial(){
    cd "$base"
    mkdir "$1";cd "$1"
    : >result
    start=$EPOCHREALTIME
    if [[ $1 == cpu ]];then
        cpu ../keys all
    else
        "$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/gpu" "$cap" <../tasks
        cat gpu/proofs.tsv >>result
        if [[ $1 == hybrid ]];then
            stamp first
            awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a){print $2,$1}' result.signs gpu/scores.tsv |
                sort -k1,1n -k2,2 |cut -d' ' -f2 >todo
            cat todo <(cut -f1 result.signs)|sort|cmp - <(sort ../keys)
            n=$(( ($(wc -l <todo)+3)/4 ))
            head -n "$n" todo >top
            tail -n +"$((n+1))" todo >rest
            cpu top a
            stamp quarter
            cp result.signs quarter.tsv
            cpu rest b
        fi
    fi
    stamp "$1"
    zstd -q -c result >result.zst
}
case $rank in
    0) order=(hybrid gpu cpu);;
    1) order=(cpu gpu hybrid);;
    2) order=(gpu hybrid cpu);;
    3) order=(cpu hybrid gpu);;
esac
for lane in "${order[@]}";do trial "$lane";done
cd "$base"
cat times.tsv
touch COMPLETE
