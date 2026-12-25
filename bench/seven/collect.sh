#!/usr/bin/env bash
set -euo pipefail
src=bench/seven
out=$src/large
mkdir -p "$out"
echo 'material,turn,wins,draws,losses,max_plies,example_result,fen' >"$out/results.csv"
echo 'material,lane,threads,entries,rounds,gpu_s,verify_s' >"$out/jobs.csv"
printf 'material\tturn\tfen\ttrace\n' >"$out/lines.tsv"
printf 'material\tfen\tpublic\ttrace\n' >"$out/samples.tsv"
: >"$out/tables.sha256"
for file in build/eight/lane*/*.csv;do
 b=${file%.csv}
 pair=${b##*/}
 lane=$(basename "$(dirname "$file")")
 mat=$(head -1 "$file"|cut -d, -f1)
 [[ ${mat:0:1}${mat:8:1} == "$pair" ]]
 test "$(wc -l <"$file")" -eq 2
 test "$(wc -l <"$b.tsv")" -eq 2
 awk -F, -v mat="$mat" '$1!=mat||$2!=(NR==1?"w":"b")||$3+$4+$5!=35409322944||$7!=($6%2==0?"win":"loss"){exit 1}' "$file"
 while IFS=, read -r m t w d l plies outcome fen;do
   grep -Fq "$mat unclocked=$outcome plies=$plies " "$b.tsv"
 done <"$file"
 test "$(grep -c 'unknown' "$b.samples")" -eq 1
 grep -q "  $mat.i16$" "$b.sha256"
 cat "$b.sha256" >>"$out/tables.sha256"
 cat "$file" >>"$out/results.csv"
 cat "$b.tsv" >>"$out/lines.tsv"
 sed 's/ *$//' "$b.samples" >>"$out/samples.tsv"
 awk -v lane="$lane" 'BEGIN{OFS=","}NR==1{threads=$1;next}{for(i=2;i<=5;i++)sub(/^[^=]*=/,"",$i);if($2!=19878918144||$4<=0||$5<=0)exit 1;print $1,lane,threads,$2,$3,$4,$5}' "$b.log" >>"$out/jobs.csv"
 if [[ -s "$b.dag.gz" ]];then
   cp "$b.dag.gz" "$src/proofs/8-$pair.dag.gz"
 fi
done
n=$(wc -l <"$out/tables.sha256")
test "$n" -eq "$(cut -d, -f1 "$out/jobs.csv"|tail -n +2|sort -u|wc -l)"
if [[ ${1:-} != partial ]];then test "$n" -eq 25;fi
echo "$n classes"
bash "$src/certs/replay.sh"
