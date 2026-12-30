#!/usr/bin/env bash
# Offline consistency checks for the published counters and crossover order.
# Use run.sh to regenerate and check actual certificates.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")"
for i in 0 1 2 3;do
    (
        cd "rank$i"
        awk -F'[\t,]' -v r="$i" '
            function need(v){if(!v){print FILENAME, FNR >"/dev/stderr";exit 1}}
            FILENAME=="traces.tsv" {++n[$1];cpu[$1]+=$7;next}
            FILENAME=="batches.csv" {work[$1]+=$3;++nc[$1];next}
            FILENAME=="rounds.tsv" {if(FNR>1)gpu+=$5;next}
            FILENAME=="signs.tsv" {need($3==1);++hits[$1];next}
            {m=$2;need(++seen[m]==1 && NF==12 && $1==r && $3>0 && $6==0 && $7==n[m] && $8==cpu[m])
             need($9==(m~/128$/?gpu:work[m]+0) && $10==hits[m]+0 && $11>0 && length($12)==64)}
            END{need(FNR==5 && nc["cpu16"]==10 && nc["cpu64"]==10)}' \
            traces.tsv batches.csv rounds.tsv signs.tsv results.tsv
        awk -v r="$i" '
            function need(v){if(!v){print FILENAME, FNR >"/dev/stderr";exit 1}}
            FILENAME=="repeat-traces.tsv" {++n[$1];cpu[$1]+=$7;next}
            FILENAME=="repeat-rounds.tsv" {gpu[$1]+=$6;hits[$1]+=$7;next}
            {i=$2; first=(i==1 || i==4); hybrid=(r%2==0?first:!first)
             need(NF==13 && $1==r && i==FNR && $3==(hybrid?"counter128":"delay"))
             need($4>0 && $7==0 && $8==n[i] && $9==cpu[i] && $10==gpu[i]+0 && $11==hits[i]+0)
             need($12>0 && length($13)==64)}
            END{need(FNR==4)}' repeat-traces.tsv repeat-rounds.tsv repeat-results.tsv
    )
done
awk '{
    if($3=="counter128")h[$1]+=$4;else c[$1]+=$4
    by[$3]+=$4
}
END{
    print "worker CPU_s hybrid_s CPU_over_hybrid"
    for(r=0;r<4;r++)printf "%d %.3f %.3f %.3f\n",r,c[r]/2,h[r]/2,c[r]/h[r]
    printf "mean %.3f %.3f %.3f\n",by["delay"]/8,by["counter128"]/8,by["delay"]/by["counter128"]
}' rank?/repeat-results.tsv
