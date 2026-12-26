#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/knight
s=bench/knight
out="$d/results-k"
mkdir -p "$out"
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
p='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 d7c5'
AUDIT=1 "$s/run.sh"
for i in "$d"/score[0-9]*;do awk -v p="$(basename "$i")" '{print p,$0}' "$i";done >"$out/ranks.txt"
"$s/join.sh" g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 d7c5
mv "$d/joined.dag" "$d/nc5.dag"
fen=$(build/paths fen "$start" $p)
stats=$("$d/check" "$fen" "$d/nc5.dag")
printf '%s\n' "$stats" >"$out/nc5.csv"
{
  echo 'wave,id,target,path,status,nodes,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,visits,rss_kib,elapsed_ns'
  for wave in $(awk -F'wave.sh" ' 'NF>1{split($2,x," ");print x[1]}' "$s/run.sh");do
    test "$(wc -l <"$d/$wave/data")" = "$(wc -l <"$d/$wave/list")"
    cat "$d/$wave/data"
  done
} |gzip -n9 >"$out/trials.csv.gz"
{
  gzip -dc "$out/trials.csv.gz" |
  awk -F, '$5~/^(graph|win|loss)$/{
    if(seen[$4]&&seen[$4]<=$6)next
    seen[$4]=$6
    f=$1"/"$2($5=="graph"?".dag":".json")
    line[$4]=f"\t"$3"\t"$6"\t"$4
  }END{for(i in line)print line[i]}'
  printf 'nc5.dag\twhite\t%s\t%s\n' "$(cut -d, -f2 <<<"$stats")" "$p"
} |sort >"$out/certificates.tsv"
cut -f1 "$out/certificates.tsv" |
  tar --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$d" -cf - -T - |
  gzip -n9 >"$out/proofs.tar.gz"
"$s/replay.sh" "$out"
