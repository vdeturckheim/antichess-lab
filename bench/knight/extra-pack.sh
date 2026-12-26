#!/usr/bin/env bash
# Audit the input lists, build aggregate strategies, then replay every
# retained stream with a generator independent of the search.
set -euo pipefail
export LC_ALL=C
s=bench/knight
d=build/knight
out=$d/third-checkpoint
mkdir -p "$out"
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
root='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2'
p='g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 g7g5'
e='f2f4 g5f4 e2e3 f4e3 d2e3 e6e5 e3d2 e5e4'
r="$e a2c2 d7c5"
k="$r b4c5 f8g7 c2c3 g7c3 d2c3"
AUDIT=1 "$s/third.sh"
if [[ ! -x "$d/aliases" ]];then c++ -O3 -std=c++23 "$s/aliases.cpp" -o "$d/aliases";fi
{ cat "$d"/dGraph*/{list,open};cut -f4 "$d"/dGraph*/verified; } |sed -E 's/^[0-9]+ //' |sort -u |"$d/aliases" >"$d/dshared.alias"
{
  echo 'wave,id,target,path,status,nodes,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,visits,rss_kib,elapsed_ns'
  for w in $(awk -F'wave.sh" ' 'NF>1{split($2,x," ");print x[1]}' "$s/third.sh");do
    test "$(wc -l <"$d/$w/list")" = "$(wc -l <"$d/$w/data")"
    cat "$d/$w/data"
  done
} |gzip -n9 >"$out/trials.csv.gz"
{
  echo 'wave,id,path,expanded,stored,generated,visits,verified,remaining,rss_kib,elapsed_ns,imports,cuts'
  for w in $(awk -F'(advance|use-bounded).sh" ' 'NF>1{split($2,x," ");print x[1]}' "$s/third.sh");do
    test "$(wc -l <"$d/$w/list")" = "$(wc -l <"$d/$w/csv")"
    while IFS=, read -r wave id rest;do
      extra=$(awk '$1=="#imports"{a=$2}$1=="#cuts"{b=$2}END{print a+0","b+0}' "$d/$wave/$id.log")
      echo "$wave,$id,$rest,$extra"
    done <"$d/$w/csv"
  done
} |gzip -n9 >"$out/harvested.csv.gz"
: >"$d/extra-roots"
white() {
  local name=$1 tail=$2 fen stats
  "$s/join-extra.sh" $p $tail >"$out/$name.txt"
  if [[ -s "$d/joined.dag" ]];then
    cp "$d/joined.dag" "$d/$name.dag"
    fen=$(build/paths fen "$start" $root $p $tail)
    stats=$("$d/check" "$fen" "$d/$name.dag")
    echo "$d/$name.dag $root $p $tail" >>"$d/extra-roots"
    printf '%s.dag\twhite\t%s\t%s\n' "$name" "$(cut -d, -f2 <<<"$stats")" "$root $p $tail"
  fi
}
{
  gzip -dc "$out/trials.csv.gz" |awk -F, '$5~/^(graph|win|loss)$/{print $1"/"$2($5=="graph"?".dag":".json")"\t"$3"\t"$6"\t"$4}'
  cat "$d"/dGraph*/verified
  white after-a7-e5 'a6a7 e6e5'
  white after-e3 "$k e4e3"
  white after-h6 "$k h7h6"
  white after-bg7 "$r b4c5 f8g7"
  white after-r-e3 "$r c2c5 e4e3"
  white after-r-nf5 "$r c2c5 e7f5"
  h5="$r c2c5 h7h5"
  white after-r-rh2 "$h5 c5h5 h8h5 f1d3 e4d3 d2d3 h5h2 h1h2"
  if [[ -s "$d/after-r-rh2.dag" ]];then
    fen=$(build/paths fen "$start" $root $p $h5)
    for line in 'e4d3 d2d3 h5h2 h1h2' 'h5h2 h1h2 e4d3 d2d3';do
      echo "$d/after-r-rh2.dag c5h5 h8h5 f1d3 $line"
    done |"$d/join" "$fen" >"$d/after-r-h5.dag"
    stats=$("$d/check" "$fen" "$d/after-r-h5.dag")
    echo "$stats" >"$out/after-r-h5.txt"
    echo "$d/after-r-h5.dag $root $p $h5" >>"$d/extra-roots"
    printf 'after-r-h5.dag\twhite\t%s\t%s\n' "$(cut -d, -f2 <<<"$stats")" "$root $p $h5"
  fi
  white after-bxd2 "$r c2c5 e7f5 c5f5 f8b4 f5f7 b4d2"
  white after-rc5 "$r c2c5"
  white after-nc5 "$r"
  white after-e4 "$e"
  kd=${e% e5e4}
  white after-bh6 "$kd f8g7 g1e2 g7h6"
  white after-ng6 "$kd f8g7 g1e2 e7g6"
  white after-f6 "$kd f8g7 g1e2 f7f6"
  white after-15bg7 "$kd f8g7"
  white after-kd8-e4 "$kd e8d8 f1d3 e5e4"
  white after-15kd8 "$kd e8d8"
  white after-kd2 "$kd"
  white after-14e5 "${kd% e3d2}"
  # Cover both recaptures after 17.Nd4 Bxd2.
  base=$(sed -n '6p' "$d/dGraph56/list"|cut -d' ' -f2-)
  fen=$(build/paths fen "$start" $base)
  {
    for wave in dBlack24 dBlack25 dBlack26;do
      while read -r id moves;do
        [[ $moves == "$base "* && -f "$d/$wave/$id.dag" ]] || continue
        if [[ $wave == dBlack24 && $id == 43 ]];then continue;fi
        if [[ $wave == dBlack25 && ( $id == 1 || $id == 10 ) ]];then continue;fi
        echo "$d/$wave/$id.dag ${moves#"$base "}"
      done <"$d/$wave/list"
    done
  }|build/join-dag "$fen" >"$d/refute-nd4.dag"
  stats=$(build/check-dag "$fen" "$d/refute-nd4.dag")
  echo "$stats" >"$out/refute-nd4.txt"
  printf 'refute-nd4.dag\tblack\t%s\t%s\n' "$(cut -d, -f2 <<<"$stats")" "$base"
  # Complete a seven-man Black proof below 24...Rxf4. The two K promotion
  # branches were extracted separately and independently checked.
  base=$(sed -n '12p' "$d/dGraph38/list"|cut -d' ' -f2-)
  fen=$(build/paths fen "$start" $base)
  {
    for wave in dBlack15 dBlack16;do
      while read -r id moves;do
        file="$d/$wave/$id.dag"
        if [[ $wave == dBlack16 ]];then
          if [[ $id == 5 ]];then file="${KING_DIR:-proving-c4/king}/rook-h4.dag";fi
          if [[ $id == 10 ]];then file="${KING_DIR:-proving-c4/king}/rook-g4.dag";fi
        fi
        [[ $moves == "$base "* ]]
        echo "$file ${moves#"$base "}"
      done <"$d/$wave/list"
    done
  } |build/join-dag "$fen" >"$d/after-rxf4.dag"
  stats=$(build/check-dag "$fen" "$d/after-rxf4.dag")
  echo "$stats" >"$out/after-rxf4.txt"
  printf 'after-rxf4.dag\tblack\t%s\t%s\n' "$(cut -d, -f2 <<<"$stats")" "$base"
  black="$root $p $k h7h6 c1h6 h8h6 g1e2 h6a6 c5c6 e7c6"
  fen=$(build/paths fen "$start" $black)
  awk -v d="$d/" '$1>=20{print d"dBlack3/"$1".dag",$NF}' "$d/dBlack3/list" |build/join-dag "$fen" >"$d/after-nxc6.dag"
  stats=$(build/check-dag "$fen" "$d/after-nxc6.dag")
  echo "$stats" >"$out/after-nxc6.txt"
  printf 'after-nxc6.dag\tblack\t%s\t%s\n' "$(cut -d, -f2 <<<"$stats")" "$black"
} |awk -F'\t' '{if(seen[$4]&&seen[$4]<=$3)next;seen[$4]=$3;r[$4]=$0}END{for(i in r)print r[i]}' |sort >"$out/certificates.tsv"
cut -f1 "$out/certificates.tsv"|tar --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$d" -cf - -T -|gzip -n9 >"$out/proofs.tar.gz"
"$s/replay.sh" "$out"
