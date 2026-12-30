#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
if [[ $# != 2 ]];then echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2;fi
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2"
cd "$2"
base=$(cat "$d/key")
mkdir streams
zstd -qdc "$d/decisions.zst" >moves
test "$(wc -l <moves)" -eq "$(awk '{n+=$5}END{print n}' "$d/sign")"
exec 8<moves
i=0
while read -r k sign nodes states choices depth;do
   i=$((i+1))
   [[ "$sign" == 1 && "$choices" =~ ^[0-9]+$ ]]
   head -n "$choices" <&8 >"streams/$i.dag"
   printf '%s\t1\t0\n' "$k" >>manifest
done <"$d/sign"
exec 8<&-
"$w/verify-dag" streams <manifest >direct
"$w/verify-dag-bits" streams <manifest|cmp - direct
cmp "$d/sign" direct
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >signed
"$w/bits" <trees|cmp - signed
cmp "$d/tsign" signed
cat signed direct >checked
# Each certificate starts after a White move and verifies a Black strategy.
# Every Black choice in the partial strategy must be consistent on its history.
awk -v base="$base" '
index($1,base)!=1 || length($1)<109 || (length($1)-109)%8!=0 ||
  $2!=1 || seen[$1]++{exit 1}
{
  for(i=93;i<length($1);i+=8){
    p=substr($1,1,i)
    m=substr($1,i+1,4)
    if(p in move && move[p]!=m && i!=101) exit 1
    if(i==101 && m!="e8f7" && m!="h6f7") exit 1
    move[p]=m
    print p m
  }
}' checked|sort -u >parents
"$w/check" --positions <parents | "$w/expand" |cut -f1 >edges
awk '
FILENAME==ARGV[1] {if(marked[$1]++)exit 1;next}
FILENAME==ARGV[2] {above[substr($1,1,length($1)-4)]=1;next}
{
    p=substr($1,1,length($1)-4);n[p]++
    if($1 in marked){direct[p]++;delete marked[$1];if($1 in above)exit 1}
    else if($1 in above)deeper[p]++
    else print $1
}
END{
    if(length(marked))exit 1
    for(p in n)print p,n[p],direct[p]+0,deeper[p]+0 >"count"
}' checked parents edges |sort >gaps
sort count >coverage
cmp "$d/gaps" gaps
cmp "$d/coverage" coverage
echo "Two verifiers agree on every full history and both reply sets"
