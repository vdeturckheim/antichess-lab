#!/usr/bin/env bash
# Save completed work locally. Call after all listed waves have drained.
set -euo pipefail
export LC_ALL=C
d=build/knight
s=bench/knight
out="$d/ba6-checkpoint"
mode=1
scripts=("$s/ba6.sh")
records=("$d"/bGraph*/verified)
if [[ ${SECOND:-0} == 1 ]];then
  out="$d/second-checkpoint"
  mode=2
  scripts+=("$s/second.sh")
  records+=("$d"/cGraph*/verified)
fi
mkdir -p "$out"
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
base='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6'
for script in "${scripts[@]}";do AUDIT=1 "$script";done
{
  echo 'wave,id,target,path,status,nodes,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,visits,rss_kib,elapsed_ns'
  for w in $(awk -F'wave.sh" ' 'NF>1{split($2,x," ");print x[1]}' "${scripts[@]}");do
    test "$(wc -l <"$d/$w/data")" = "$(wc -l <"$d/$w/list")"
    cat "$d/$w/data"
  done
} |gzip -n9 >"$out/trials.csv.gz"
{
  echo 'wave,id,path,expanded,stored,generated,visits,verified,remaining,rss_kib,elapsed_ns,imports'
  for w in $(awk -F'advance.sh" ' 'NF>1{split($2,x," ");print x[1]}' "${scripts[@]}");do
    test "$(wc -l <"$d/$w/csv")" = "$(wc -l <"$d/$w/list")"
    while IFS=, read -r wave n rest;do
      hits=$(awk '$1=="#imports"{print $2}' "$d/$wave/$n.log")
      echo "$wave,$n,$rest,${hits:-0}"
    done <"$d/$w/csv"
  done
} |gzip -n9 >"$out/harvested.csv.gz"
{
  gzip -dc "$out/trials.csv.gz" |
  awk -F, '$5~/^(graph|win|loss)$/{print $1"/"$2($5=="graph"?".dag":".json")"\t"$3"\t"$6"\t"$4}'
  cat "${records[@]}"
  for variant in 'h8g8 d2c2 d7c5' 'h8g8 d2c2 g8h8 c1h6 g7h6 g1h3 h6h5' 'h8g8 d2c2 g8h8 c1h6 g7h6 g1h3 f7f5';do
    key=${variant##* }
    BA6=$mode "$s/join.sh" g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 $variant >"$out/line-$key.txt"
    if [[ -s "$d/joined.dag" ]];then
      cp "$d/joined.dag" "$d/line-$key.dag"
      stats=$("$d/check" "$(build/paths fen "$start" $base $variant)" "$d/line-$key.dag")
      printf 'line-%s.dag\twhite\t%s\t%s\n' "$key" "$(cut -d, -f2 <<<"$stats")" "$base $variant"
    fi
  done
  if [[ $mode == 2 ]];then
    # Zero Black choices require an empty stream. Preserve the original
    # rejected status in the trial log and accept only on standalone replay.
    awk -F, '$5=="rejected"{print $1,$2,$4}' "$d"/cBlack{5,10}/data |
    while read -r wave id moves;do
      file=$wave/$id.tmp.dag
      test -f "$d/$file" && test ! -s "$d/$file"
      stats=$(build/check-dag "$(build/paths fen "$start" $moves)" "$d/$file")
      if [[ $wave == cBlack10 ]];then
        [[ $stats == win,1,1,0,0,0 ]]
      else
        [[ $stats == loss,*,0,*,* ]]
      fi
      printf '%s\tblack\t%s\t%s\n' "$file" "$(cut -d, -f2 <<<"$stats")" "$moves"
    done
    for variant in 'e2e4 f7f6' 'e2e4 e7f5' 'e2e4 d7c5' 'e2e3 h7h6' 'e2e3 e8d8' 'e2e4 f7f6 e4e5 f6e5 g1e2 e5e4 d2d3 e4d3 c1g5 d3e2 g5e7' 'e2e4 f7f6 e4e5 f6e5 g1e2 e5e4 d2d3 e4d3 c1g5 d3e2 g5e7 e2f1n h1f1 e8e7';do
      key=${variant// /-}
      BA6=2 "$s/join.sh" g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 g7g5 $variant >"$out/twelve-$key.txt"
      if [[ -s "$d/joined.dag" ]];then
        cp "$d/joined.dag" "$d/twelve-$key.dag"
        stats=$("$d/check" "$(build/paths fen "$start" $base g7g5 $variant)" "$d/twelve-$key.dag")
        printf 'twelve-%s.dag\twhite\t%s\t%s\n' "$key" "$(cut -d, -f2 <<<"$stats")" "$base g7g5 $variant"
      fi
    done
    prefix="g7g5 f2f4 g5f4 e2e3 f4e3 d2e3"
    for key in d7c5 e5e4 f8g7 e8d8;do
      BA6=2 "$s/join.sh" g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 $prefix e6e5 e3d2 "$key" >"$out/fifteen-$key.txt"
      if [[ -s "$d/joined.dag" ]];then
        cp "$d/joined.dag" "$d/fifteen-$key.dag"
        stats=$("$d/check" "$(build/paths fen "$start" $base $prefix e6e5 e3d2 "$key")" "$d/fifteen-$key.dag")
        printf 'fifteen-%s.dag\twhite\t%s\t%s\n' "$key" "$(cut -d, -f2 <<<"$stats")" "$base $prefix e6e5 e3d2 $key"
      fi
    done
    for key in d7c5 h7h6 f7f6 d7e5 e8d8 e6e5 f8g7;do
      BA6=2 "$s/join.sh" g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 $prefix "$key" >"$out/fourteen-$key.txt"
      if [[ -s "$d/joined.dag" ]];then
        cp "$d/joined.dag" "$d/fourteen-$key.dag"
        stats=$("$d/check" "$(build/paths fen "$start" $base $prefix "$key")" "$d/fourteen-$key.dag")
        printf 'fourteen-%s.dag\twhite\t%s\t%s\n' "$key" "$(cut -d, -f2 <<<"$stats")" "$base $prefix $key"
      fi
    done
  fi
  for m in f7f6 h8g8 e8d8 g7g6 g7g5 f7f5;do
    BA6=$mode "$s/join.sh" g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 "$m" >"$out/$m.txt"
    if [[ -s "$d/joined.dag" ]];then
      cp "$d/joined.dag" "$d/after-$m.dag"
      stats=$("$d/check" "$(build/paths fen "$start" $base "$m")" "$d/after-$m.dag")
      printf 'after-%s.dag\twhite\t%s\t%s\n' "$m" "$(cut -d, -f2 <<<"$stats")" "$base $m"
    fi
  done
} |awk -F'\t' '{if(seen[$4]&&seen[$4]<=$3)next;seen[$4]=$3;line[$4]=$0}END{for(i in line)print line[i]}' |sort >"$out/certificates.tsv"
cut -f1 "$out/certificates.tsv" |
  tar --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$d" -cf - -T - |
  gzip -n9 >"$out/proofs.tar.gz"
"$s/replay.sh" "$out" |tee "$out/replayed"
if [[ $mode == 1 ]];then exit 0;fi
c++ -std=c++23 -O3 "$s/lock.cpp" -o "$d/lock"
"$d/lock" "$d/bBlack4/1.dag" "$d/bBlack5/1.dag" "$d/cBlack11" "$d/cBlack12" |tee "$out/lock.txt"
