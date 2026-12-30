#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
pair=$(realpath "$1")
tools=$(realpath "$2")
mkdir "$3"
cd "$3"
echo 'arm,requests,expanded,checked,distinct_boards,internal,confirmed,deferred,shallow,service_ms,request_us,epoch_us,wall_us' >paired.csv
echo $'arm\thistory\tsign' >membership.tsv
for arm in warm restart resume;do
    d=$pair/$arm
    for f in "$d"/runs/*.tar.zst;do
        tar -I zstd -xOf "$f" gpu/rounds.tsv tasks.tsv
    done |awk -F'\t' '
        NF==12&&$1==1{ms+=$10;us+=$11;next}
        NF==4||NF==5{split($2,a," ");k=a[1]" "a[2]" "a[4];count[k]++}
        END{print ms,us,length(count)}' >stats
    for f in "$d"/runs/*.tar.zst;do
        tar -I zstd -xOf "$f" gpu/proofs.tsv
    done >book
    "$tools/check" <book >signed
    "$tools/bits" <book|cmp - signed
    awk -F'\t' 'FILENAME==ARGV[1]{s[$1]=$2;next}
        $5 && (!($1 in s)||$5!=s[$1]){exit 1}
        $5{delete s[$1]}END{if(length(s))exit 1}' signed "$d/scores"
    n=0;m=0
    if [[ -e $d/VERIFIED ]];then
        n=$(wc -l <"$d/replay/confirmed.tsv")
        awk -F'\t' -v a="$arm" 'BEGIN{OFS="\t"}{print a,$0}' "$d/replay/confirmed.tsv" >>membership.tsv
        awk -F'\t' 'FILENAME==ARGV[1]{s[$1];next}$1 in s' "$d/replay/confirmed.tsv" "$d/replay/all" >>parents
    fi
    if [[ -s $d/replay/deferred.tsv ]];then m=$(wc -l <"$d/replay/deferred.tsv");fi
    awk -v a="$arm" -v wall="$(cat "$d/wall")" -v n="$n" -v m="$m" '
        BEGIN{OFS=","}
        FILENAME==ARGV[1]{ms=$1;us=$2;boards=$3;next}
        FILENAME==ARGV[2]{expansions+=$8;next}
        FNR>1{q+=$4;s+=$5;parents+=$7;near+=$8;micros+=$3}
        END{print a,q,expansions,s,boards,parents,n,m,near,ms,us,micros,wall}
    ' stats "$d/scores" "$d/rounds.tsv" |tee -a paired.csv
done
awk -F'\t' '!used[$1]++' parents|gzip -nc >parents.tsv.gz
gzip -dc parents.tsv.gz|"$tools/check" >proof-count
gzip -dc parents.tsv.gz|"$tools/bits"|cmp - proof-count
rm -f book parents stats signed
