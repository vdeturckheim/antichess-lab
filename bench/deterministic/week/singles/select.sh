#!/usr/bin/env bash
# Select exactly one representative of each forced line for discovery.
# Never attach its outcome to another history without replay.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
for d in "$p"/data/{A,B,C,D};do
    for f in cuda high;do zstd -qdc "$d/$f.scores.zst"|awk '$5{print $1,$5}';done >new
    awk '$2{print $1,$2}' "$d/cpu.metrics" >>new
    awk '
        FILENAME==ARGV[1]{if($6==1&&!$7&&!$5)wanted[$2]=$3;next}
        {k=$1;sub(/[a-h][1-8][a-h][1-8][nbrqk]?$/,"",k);if(k in wanted)delete wanted[k]}
        END{for(k in wanted)print k,wanted[k]}' "$d/groups" new >parents
    awk 'FILENAME==ARGV[1]{s[$1]=$2;next}
        {k=$1;sub(/[a-h][1-8][a-h][1-8][nbrqk]?$/,"",k);if(k in s)print $1,s[k]}' parents "$d/test.keys" >>candidates
done
cut -d' ' -f1 candidates|sort -u|"$w/canonical" >boards
awk 'FILENAME==ARGV[1]{replies[$1]=$2;next}
     {print replies[$1],$1,$2,$3,$4,$5}' candidates boards|sort -k1,1nr -k2,2 |
    awk '!seen[$3" "$4" "$5" "$6]++{print $2}'
