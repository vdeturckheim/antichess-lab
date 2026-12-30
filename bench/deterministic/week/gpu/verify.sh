#!/usr/bin/env bash
# Replay the compact parent union and verify the per-trial membership lists.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
check=$(realpath "$1")
audit=$(realpath "$2")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
for cohort in holdout secondary;do
    prefix=$p/$cohort
    gzip -dc "$prefix.keys.gz" >keys
    "$check" --positions <keys >positions
    awk '{sub(/[a-h][1-8][a-h][1-8][nbrqk]?$/,"",$1);print $1}' keys |sort -u >parents
    "$check" --positions <parents >parent.positions
    for group in positions parent.positions;do
        cut -f2 "$group"|sed 's/ [0-9]*$//'|sort -u >"$cohort.$group"
    done
    gzip -dc "$prefix.parents.tsv.gz" >certs
    "$check" <certs >replayed
    "$audit" <certs |cmp - replayed
    gzip -dc "$prefix.observed.tsv.gz" >observed
    awk 'BEGIN{FS="\t"}
        FILENAME==ARGV[1]{ok[$1];next}
        FILENAME==ARGV[2]{if(!($1 in ok))exit 1;v[$1]=$2;next}
        FILENAME==ARGV[3]{if(FNR>1){split($0,c,",");t=c[1]"-"c[2]
            need[t]=c[10];pos[t]=c[11];neg[t]=c[12]};next}
        {if(!($1 in need)||seen[$1,$2]++||!($2 in v)||$3!=v[$2])exit 1
            all[$2];n[$1]++;if($3==1)p[$1]++;else m[$1]++}
        END{if(!length(need)||length(all)!=length(v))exit 1
            for(t in need)if(n[t]!=need[t] || p[t]+0!=pos[t] || m[t]+0!=neg[t])exit 1}
    ' parents replayed "$prefix.results.csv" observed
    awk -v set="$cohort" '{n+=$3}END{print set,NR,"parents",n,"nodes"}' replayed
done
for group in positions parent.positions;do
    comm -12 "holdout.$group" "secondary.$group" >overlap
    test ! -s overlap
done
"$check" --positions <"$p/hard.keys" >hard
awk -F'\t' 'FILENAME==ARGV[1]{k[$1];next}
    FNR==1{next}
    !($2 in k)||seen[$1,$2]++||$6!=0||$7!=2000000{exit 1}
    {m[$1];n+=$5}
    END{if(length(k)!=12 || length(m)!=4 || length(seen)!=48 || n!=14593419)exit 1}
' hard "$p/hard.tsv"
echo "hard queue 48 unresolved probes"
