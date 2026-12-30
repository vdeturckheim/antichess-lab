#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 1; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"; cd "$2"
q=xc2c4b8c6d1a4
r=${q}d7d5
check(){
  "$w/check" <"$1" >"$1.sign"
  "$w/bits" <"$1" |cmp - "$1.sign"
  awk -v n="$2" -v total="$3" '$2!=1{exit 1} {s+=$3}
    END{if(NR!=n || s!=total) exit 1;print FILENAME,NR,s}' "$1.sign"
}
zstd -qdc "$d/white.zst" >white
zstd -qdc "$d/black.zst" >black
check white 14 15842
check black 54 47402
printf '%s\n' "$q" "${q}b7b5a4b5" |"$w/check" --positions|"$w/expand" |cut -f1 |sort >options
awk 'FILENAME==ARGV[1]{actual[$1]=1; count[length($1)]++; next}
 !actual[$1]{exit 1} {seen[length($1)]++}
 END{for(i=17;i<=25;i+=8)if(count[i]!=22 || seen[i]!=7)exit 1}' options white.sign
cut -f1 white |sort |comm -23 options - >unclassified
: >candidates
for line in 'a4c6b7c6 g2g4' 'a4a7c6a7 g2g4' 'a4a7a8a7 d2d4';do
  read -r capture gap <<<"$line"
  src=${r}${capture}c4d5d8d5
  dst=${r}c4d5d8d5${capture}
  grep "^$src" black >"$capture.primary"
  awk -v dst="$dst" '{print dst substr($0,34)}' "$capture.primary" >"$capture.second"
  cat "$capture."{primary,second} |sort >"$capture.wins"
  printf '%s\n' "${src}${gap}" "${dst}${gap}" >"$capture.open"
  head -1 "$capture.open" >>candidates
  printf '%s\n' "$src" "$dst" |"$w/check" --positions |cut -f2 |uniq >"$capture.fen"
  [[ $(wc -l <"$capture.fen") == 1 ]]
done
cat *.wins >all
check all 108 94804
cmp candidates "$d/candidates"
for arm in a4a7c6a7 a4a7a8a7;do
  cat a4c6b7c6.wins "$arm.wins" >"$arm.trees"
  cat a4c6b7c6.open "$arm.open" >"$arm.gaps"
  cut -f1 "$arm.trees" |cat - "$arm.gaps" >leaves
  awk -v q="$q" 'length!=37 || index($1,q)!=1 || seen[$1]++{exit 1}
    {for(i=length($1)-4;i>=length(q);i-=4)print substr($1,1,i)}' leaves |sort -u >"$arm.parents"
  "$w/check" --positions <"$arm.parents" |"$w/expand" |cut -f1 >legal
  awk -v q="$q" 'FILENAME==ARGV[1]{legal[$1]=1;n[substr($1,1,length($1)-4)]++;next}
    FILENAME==ARGV[2]{p[$1]=1}
    $1!=q {if(!legal[$1])exit 1;c[substr($1,1,length($1)-4)]++}
    END{for(i in p)if(!n[i] || c[i]!=(length(i)%8==1?n[i]:1))exit 1}' legal "$arm.parents" leaves
done
sed 's/$/d5a2a1a2c8g4a2a7/' a4a7c6a7.gaps >forced
cut -c1-37 forced |"$w/check" --positions |"$w/expand" |cut -f1 |grep 'd5a2$' >level
for n in 45 49 53; do
  "$w/check" --positions <level |"$w/expand" |cut -f1 |sort >next
  cut -c1-"$n" forced |sort |cmp - next
  mv next level
done
"$w/check" --positions <forced |"$w/expand" |cut -f1 |sort >options7
{ sed 's/$/g4e2/' forced;sed 's/$/a8a7/' forced; } |sort |cmp - options7
echo 'Both strategies leave four histories on two boards. 2.Qa4 remains open.'
