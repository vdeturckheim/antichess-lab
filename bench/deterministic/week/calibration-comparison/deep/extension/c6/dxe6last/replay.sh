#!/usr/bin/env bash
# Require a fresh check of the previous graph transfer before counting it.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: replay.sh WHITE_CHECKERS WEEK_BIN COMPACT_REPLAY NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
in=$(realpath "$3")
mkdir "$4";cd "$4"
p=$(cat "$here/anchor")
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
kids "$p" >legal
for a in a7a5 a7a6;do
  k=$p$a
  for m in b5a6 a8a6 f1a6;do
    [[ $(kids "$k") == "$k$m" ]]
    k=$k$m
  done
  echo "$k" |"$bin/check" --positions|cut -f2 >>boards
done
[[ $(sort -u boards |wc -l) == 1 ]]
zstd -dc "$here/wins.zst" >cold
awk -v p="$p" 'index($1,p)==1&&length($1)==length(p)+4' "$in/all" >prior
cat prior cold >trees
for v in check bits;do
    "$bin/$v" <cold |cmp - "$here/sign.tsv"
    "$bin/$v" <trees >"$v.tsv"
done
cmp check.tsv bits.tsv
bash "$here/swap.sh" "$w" "$in" transfer
cmp transfer/parent.verify.tsv "$here/swap.tsv"
mkdir graphs
n=$(wc -l <"$here/manifest")
for ((i=1;i<=n;i++));do zstd -dc "$here/$i.zst" >graphs/$i.dag;done
for v in verify verifybits;do
    /usr/bin/time -f '%e\t%M' -o "$v.time" "$w/$v" graphs <"$here/manifest" >"$v.tsv"
    cmp "$here/graph.tsv" "$v.tsv"
done
cat check.tsv verify.tsv transfer/parent.verify.tsv |awk -v p="$p" 'index($1,p)==1&&length($1)==length(p)+4&&$2==1{print $1}'|sort -u >covered
sort legal >ordered
comm -23 ordered covered >open
cmp open "$here/open"
wc -l covered legal
