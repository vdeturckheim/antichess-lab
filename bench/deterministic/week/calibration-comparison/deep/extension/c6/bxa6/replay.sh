#!/usr/bin/env bash
# Verify each strategy with both opening prefixes. No FEN result transfer.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: replay.sh WHITE_CHECKERS WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3";cd "$3"
p=$(cat "$here/anchor")
cmp "$here/anchor" "$here/../dxe6last/anchor"
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
mkdir graphs
n=$(wc -l <"$here/manifest")
for ((i=1;i<=n;i++));do zstd -dc "$here/$i.zst" >graphs/$i.dag;done
zstd -dc "$here/wins.zst" >trees
for a in a7a6 a7a5;do
  k=$p$a
  for m in b5a6 a8a6 f1a6;do
    [[ $(kids "$k") == "$k$m" ]]
    k=$k$m
  done
  echo "$k" |"$bin/check" --positions|cut -f2 >>boards
  kids "$k" |sort >"$a.legal"
  sed "s/^\(${p}\)a7a6/\1$a/" trees >"$a.trees"
  sed "s/^\(${p}\)a7a6/\1$a/" "$here/manifest" >"$a.manifest"
  for v in check bits;do
      "$bin/$v" <"$a.trees" >"$a.$v"
      sed "s/^\(${p}\)a7a6/\1$a/" "$here/sign.tsv" |cmp - "$a.$v"
  done
  for v in verify verifybits;do
      /usr/bin/time -f '%e\t%M' -o "$a.$v.time" "$w/$v" graphs <"$a.manifest" >"$a.$v"
      sed "s/^\(${p}\)a7a6/\1$a/" "$here/graph.tsv" |cmp - "$a.$v"
  done
  # Combine 11 compact replies with the two graph strategies at 18.Bd3.
  f6=${k}f7f6
  awk -v p="$f6" 'index($1,p)==1' "$a.trees" >"$a.f6.trees"
  sed -n "/^${f6}/p" "$a.manifest" >"$a.f6.manifest"
  printf '%s\t1\n' "$f6" >"$a.f6.root"
  mkdir "$a.f6.graphs"
  i=0
  while read -r key _;do
      ((++i))
      j=$(awk -v k="$key" '$1==k{print NR}' "$a.manifest")
      ln "graphs/$j.dag" "$a.f6.graphs/$i.dag"
  done <"$a.f6.manifest"
  [[ $i == 2 ]]
  : >empty
  "$w/join" "$f6" empty "$a.f6.trees" "$a.f6" "$a.f6.manifest" "$a.f6.graphs" >"$a.missing"
  [[ ! -s $a.missing ]]
  for v in verify verifybits;do
      "$w/$v" "$a.f6" <"$a.f6.root" >"$a.f6.$v"
      awk -v k="$f6" '$1!=k || $2!=1 || NF!=6{exit 1} END{if(NR!=1)exit 1}' "$a.f6.$v"
  done
  cmp "$a.f6.verify" "$a.f6.verifybits"
  cat "$a.f6.verify" "$a.check" "$a.verify" |awk -v p="$k" 'index($1,p)==1&&length($1)==length(p)+4&&$2==1{print $1}'|sort -u >"$a.covered"
  comm -23 "$a.legal" "$a.covered" >"$a.open"
  sed "s/^\(${p}\)a7a6/\1$a/" "$here/open" |cmp - "$a.open"
  wc -l "$a.covered" "$a.legal"
done
[[ $(sort -u boards |wc -l) == 1 ]]
