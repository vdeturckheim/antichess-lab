#!/usr/bin/env bash
# Seek wins for the parent mover without expanding the supplied tree.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=1 SCOUT_DN=32 SCOUT_POLICY=counter128 SCOUT_WIDTH=480 SCOUT_GROUP=1
umask 077
scout=$(realpath "$1")
owner=$(realpath "$2")
check=$(realpath "$3")
audit=$(realpath "$4")
keys=$(realpath "$5")
mkdir -- "$6"
cd "$6"
start=$(date +%s%N)
"$check" --positions <"$keys" >positions
awk -F'\t' 'BEGIN{OFS="\t"}{k=$1;sub(/[a-h][1-8][a-h][1-8][nbrqk]?$/,"",k)
    if(k==$1)exit 1;print $0,1,1,k}' positions >families
cut -f5 families |sort -u >parents
args=("$owner" "$check" "$audit")
"$scout" "${args[@]}" cheap 64000 <parents
awk -F'\t' '!$5&&!$11&&$2<=32{print $1}' cheap/scores.tsv >promising
"$scout" "${args[@]}" deep 2000000 <promising
awk -F'\t' 'FILENAME==ARGV[1]{if(!$5&&!$11&&$2<=5)pending[$1];next}
    $5 in pending' deep/scores.tsv families >siblings
"$scout" "${args[@]}" branch 8000,64000,512000 <siblings
touch pending
cat cheap/proofs.tsv deep/proofs.tsv >>pending
if [[ -e branch/parents.tsv ]];then cat branch/parents.tsv >>pending;fi
: >signs.tsv
if [[ -s pending ]];then
    "$check" <pending >signs.tsv
    "$audit" <pending |cmp - signs.tsv
fi
mv pending proofs.tsv
elapsed=$(( ($(date +%s%N)-start) / 1000 ))
awk -v wall="$elapsed" 'BEGIN{OFS="\t"}
    FILENAME~/rounds.tsv$/{if(FNR!=1){n+=$3;x+=$5;ms+=$10;request+=$11};next}
    {if($2==1)w++;else l++}
    END{print "positions","expanded","service_ms","request_us","wall_us","wins","losses"
        print n,x,ms,request,wall,w+0,l+0}' cheap/rounds.tsv deep/rounds.tsv \
    branch/rounds.tsv signs.tsv >COMPLETE
