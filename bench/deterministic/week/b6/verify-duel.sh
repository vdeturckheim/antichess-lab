#!/usr/bin/env bash
# Match every historical answer against freshly enumerated legal moves.
set -euo pipefail
umask 077
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
B6_BIN=$w bash "$d/verify.sh" >position
g++ -std=c++23 -O3 "$d/../../../frontier/expand.cpp" -o expand
./expand <position |cut -f1 |sort >legal
gzip -dc "$d/refuted.tsv.gz" |cut -f1 |sort >old
comm -23 legal old >remaining
cat "$d"/duel/{A,B,C,D}/mine |sort |cmp - remaining
for rank in A B C D;do
    p=$d/duel/$rank
    "$w/check" --positions <"$p/mine" |./expand |cut -f1|sort |cmp - "$p/answers"
    gzip -dc "$p/combined.tsv.gz" >proofs
    "$w/check" <proofs |cmp - "$p/signs"
    "$w/bits" <proofs |cmp - "$p/signs"
    awk 'FILENAME==ARGV[1]{legal[$1]=1;next}
        !($1 in legal)||$2!=1{exit 1}' "$p/answers" "$p/signs"
    awk 'FILENAME==ARGV[1]{s[$1]=$2;next}
         FILENAME==ARGV[2]{k=substr($1,1,133);n[k]++;b[k]+=(s[$1]==-1);w[k]+=(s[$1]==1);next}
         {print substr($1,130),s[$1]+0,n[$1],w[$1],b[$1],n[$1]-w[$1]-b[$1]}' \
         "$p/signs" "$p/answers" "$p/mine" |cmp - "$p/report"
    comm -23 "$p/answers" <(cut -f1 "$p/signs"|sort) >>unknown
done
awk 'NR==FNR{n+=$3;next}END{print n,"answers",FNR,"unresolved"}' \
    <(cat "$d"/duel/{A,B,C,D}/report) unknown
awk -F, '{n+=$2;t+=$6}END{print NR,"jobs",n,"expansions",t,"summed seconds"}' "$d"/duel/{A,B,C,D}/raw.csv
awk '{n+=$3}END{print NR,"verified White wins",n,"expanded nodes"}' "$d"/duel/{A,B,C,D}/signs
grep -E '^.{129}b2b[34]a4b3$' unknown >twins
[[ $(wc -l <twins) == 2 ]]
"$w/check" --positions <twins |cut -f2|sort -u >boards
[[ $(wc -l <boards) == 1 ]]
cat boards
