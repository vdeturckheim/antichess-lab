#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/ternary
r=bench/pawn/captures/wdl
test "$(find "$d/shards" -name '*.csv' |wc -l)" -eq 210
echo "file,off_target,seconds,peak_kib" >"$d/time.csv"
cat "$d"/shards/*.time >>"$d/time.csv"
test "$(wc -l <"$d/time.csv")" -eq 211
awk -F, 'NR>1 && (NF!=4 || $3<=0 || $4<=0 || seen[$1,$2]++){exit 1}' "$d/time.csv"
head -1 "$r/results.csv" >"$d/six.csv"
awk -F, '
$1!=6 || NF!=7 || $2>$3 || $3>242 || $4<2 || $4%2{exit 1}
{key=$2*243+$3; if(!total[key]) sample[key]=$5","$6","$7;total[key]+=$4;sum+=$4}
END{
 if(sum!=6*61*60*59*58/24*15625)exit 1
 for(i=0;i<243*243;i++)if(total[i])printf "6,%d,%d,%.0f,%s\n",int(i/243),i%243,total[i],sample[i]
}' "$d"/shards/*.csv >>"$d/six.csv"
if [[ -s "$r/six.csv" ]];then cmp "$r/six.csv" "$d/six.csv";fi
