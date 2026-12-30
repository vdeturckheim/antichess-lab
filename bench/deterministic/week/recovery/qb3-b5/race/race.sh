#!/usr/bin/env bash
# Rank two-ply continuations by missing replies. Only measured wins count.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=negamax128
unset WDL WDL_PIECES JOIN_COUNTER JOIN_MATERIAL JOIN_REOPEN JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT PRIOR_GRAPH
[[ $# == 6 && $4 =~ ^(plain|small|cuda|hybrid|staged|native)$ ]] ||
    { echo 'usage: race.sh BIN OWNER ROOT MODE PARENTS NEW_DIR' >&2; exit 2; }
w=$(realpath "$1")
owner=$(realpath "$2")
root=$3
mode=$4
parents=$(realpath "$5")
mkdir "$6";cd "$6"
start=$EPOCHREALTIME
"$w/check" --positions <"$parents" |"$w/expand"|cut -f1|sort -u >choices
"$w/check" --positions <choices |"$w/expand"|cut -f1|sort -u >responses
# The worklist uses four-character nonpromotion moves for these three plies.
awk -v p="$root" 'index($1,p)!=1||length($1)!=length(p)+12{exit 1}END{if(!NR)exit 1}' responses
: >hits
: >proofs
: >cpu.csv
if [[ $mode == hybrid || $mode == cuda ]];then
    "$w/check" --positions <responses|awk '$3!="b"{exit 1}{print $0"\t1"}' |
        "$w/scout" "$owner" "$w/check" "$w/bits" gpu 256000,2100000,12100000 >gpu.log
    if [[ -s gpu/proofs.tsv ]];then
        "$w/check" <gpu/proofs.tsv >hits
        "$w/bits" <gpu/proofs.tsv |cmp - hits
        awk 'NR==FNR{if($2==1)yes[$1]=1;next}$1 in yes' hits gpu/proofs.tsv >>proofs
    fi
fi
probe(){
    local key=$1 cap=$2
    "$w/jobs/split" "$key" black "$cap" 14 6 4 deferred >out 2>>cpu.csv
    if [[ ! -s deferred ]];then
        awk -v k="$key" '$1!=k{exit 1}END{if(NR!=1)exit 1}' out
        cat out >>proofs
        echo "$key 1" >>hits
        success=1
    else
        success=0
    fi
}
case "$mode" in
    native)
        "${SCREEN:?absolute path to screen}" 16000 4500000 graph <"$parents" >proofs 2>cpu.csv;;
    plain|small)
        cap=26600000
        if [[ $mode == small ]];then cap=4500000;fi
        while read -r key;do probe "$key" "$cap";done <responses;;
    staged|hybrid)
        if [[ $mode == staged ]];then
            while read -r key;do probe "$key" 180000;done <responses
        fi
        awk 'FILENAME==ARGV[1]{s[$1]=$2;next}
             {p=substr($1,1,length($1)-4);n[p]+=s[$1]==0;dead[p]+=s[$1]<0;
              if(!s[$1])todo[p]=todo[p]" "$1}
             END{for(p in n)if(!dead[p])print substr(p,1,length(p)-4),n[p],p,todo[p]}' \
            hits responses|sort -k1,1 -k2,2n -k3,3 >queue
        done_parent=
        while read -r parent cost move keys;do
            if [[ $done_parent == "$parent" ]];then continue;fi
            success=1
            for key in $keys;do
                probe "$key" 4500000
                if [[ $success == 0 ]];then break;fi
            done
            if [[ $success == 1 ]];then done_parent=$parent;fi
        done <queue;;
esac
if [[ -s proofs ]];then
    "$w/check" <proofs >audited
    "$w/bits" <proofs|cmp - audited
    awk '$2!=1{exit 1}' audited
fi
JOIN_SELECT=1 "$w/join" --forest "$root" responses proofs arms <"$parents" >manifest
cut -f1 manifest|cmp - "$parents"
awk 'NF!=3||$2!=($3==0){exit 1}$2==1{print $1}' manifest >present
"$w/verify-dag" arms <manifest >wins
"$w/verify-dag-bits" arms <manifest|cmp - wins
awk 'NF!=6||$2!=1{exit 1}{print $1}' wins|cmp - present
end=$EPOCHREALTIME
awk -F, -v mode="$mode" -v s="$start" -v e="$end" -v n="$(wc -l <wins)" \
    '{sum+=$2}END{printf "%s\t%d\t%d\t%.0f\t%.6f\n",mode,n,NR,sum,e-s}' cpu.csv >measurement
cat measurement
touch COMPLETE
