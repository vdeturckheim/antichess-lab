#!/usr/bin/env bash
# Use the existing GB10 request client from the worker, never spawn a server.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=1 SCOUT_DN=32 SCOUT_POLICY=counter128 SCOUT_WIDTH=480
umask 077
p=$(cd "$(dirname "$0")" && pwd)
scout=$(realpath "$1")
owner=$(realpath "$2")
check=$(realpath "$3")
audit=$(realpath "$4")
cohort=${6:-holdout}
case $cohort in
    holdout) order="A B B A C D D C";histories=7264;parents=498;;
    secondary) order="B F D D F B";histories=4143;parents=612;;
    *) echo "unknown cohort" >&2;exit 2;;
esac
mkdir -- "$5"
cd "$5"
gzip -dc "$p/$cohort.keys.gz" >keys
"$check" --positions <keys >positions
awk -F'\t' 'BEGIN{OFS="\t"}{k=$1;sub(/[a-h][1-8][a-h][1-8][nbrqk]?$/,"",k)
    if(k==$1)exit 1;print $0,1,1,k}' positions >families
cut -f5 families|sort -u >parents
[[ $(wc -l <keys) == "$histories" && $(wc -l <parents) == "$parents" ]]
args=("$owner" "$check" "$audit")
# Warm up the worker on an unchanged prefix. Check its output as usual.
head -n128 families |"$scout" "${args[@]}" warm 8000
echo 'trial,arm,roots,positions_requested,expansions,service_ms,request_us,wall_us,verified_inputs,parents,positive,negative,parent_nodes' >results.csv
i=0
for arm in $order;do
    ((++i));d=$i-$arm
    export SCOUT_GROUP=1
    case $arm in
        A|B)
            if [[ $arm == A ]];then export SCOUT_GROUP=0;fi
            "$scout" "${args[@]}" "$d" 8000,32000,128000,512000 <families
            signs=$d/parent-signs.tsv
            ;;
        F)
            bash "$p/focus.sh" "$scout" "$owner" "$check" "$audit" keys "$d"
            signs=$d/signs.tsv
            cut -f1,2 "$signs" >"$d/observed"
            awk -v i="$i" -v arm="$arm" -v roots="$parents" 'BEGIN{OFS=","}
                FILENAME==ARGV[1]{if(FNR>1){q=$1;x=$2;ms=$3;r=$4;time=$5};next}
                {if($2>0)p++;else m++;nodes+=$3}
                END{print i,arm,roots,q,x,ms,r,time,p+m,p+m,p+0,m+0,nodes+0}' \
                "$d/COMPLETE" "$signs" |tee -a results.csv
            continue
            ;;
        C|D)
            budget=512000
            if [[ $arm == D ]];then budget=2000000;fi
            "$scout" "${args[@]}" "$d" "$budget" <parents
            signs=$d/signs.tsv
            ;;
    esac
    awk -v i="$i" -v arm="$arm" 'BEGIN{OFS=","}
       FILENAME==ARGV[1]{if(FNR>1){q+=$3;x+=$5;ms+=$10;r+=$11};next}
       FILENAME==ARGV[2]{if(FNR>1){n=$1;v=$3;time=$5};next}
       {if($2>0)p++;else m++;nodes+=$3}
       END{print i,arm,n,q,x,ms,r,time,v,p+m,p+0,m+0,nodes+0}' \
       "$d/rounds.tsv" "$d/COMPLETE" "$signs" |tee -a results.csv
    cut -f1,2 "$signs" >"$d/observed"
done
shopt -s nullglob
awk 'BEGIN{OFS="\t"}NR==1{print "trial", $0}FNR>1{print FILENAME,$0}' ?-?/rounds.tsv ?-?/*/rounds.tsv >rounds.tsv
# Index every result by trial. Store the smallest certificate per parent.
awk -F'\t' 'BEGIN{OFS="\t"}($1 in status)&&status[$1]!=$2{exit 1}
{status[$1]=$2;split(FILENAME,a,"/");print a[1],$1,$2}' ?-?/observed |gzip -nc >observed.tsv.gz
awk -F'\t' '!($1 in rows)||length($0)<length(rows[$1]){rows[$1]=$0}
     END{for(k in rows)print rows[k]}' ?-[AB]/parents.tsv ?-[CDF]/proofs.tsv \
     |sort|gzip -nc >parents.tsv.gz
gzip -dc parents.tsv.gz |"$check" >union
gzip -dc parents.tsv.gz |"$audit" |cmp - union
