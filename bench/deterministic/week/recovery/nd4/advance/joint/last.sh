#!/usr/bin/env bash
# Find Black alternatives with just one missing White reply in the screen.
# Check every composed parent against the legal move list before use.
set -euo pipefail
export LC_ALL=C SCOUT_POLICY=bands128 SCOUT_PARENTS=0
[[ $# == 6 && $4 =~ ^[0-3]$ && ( $6 == search || $6 == replay ) ]]
w=$(realpath "$1")
owner=$(realpath "$2")
b=$(realpath "$3")
d=$(cd "$(dirname "$0")" && pwd)/data/$4
mkdir "$5";cd "$5"
"$w/check" --positions <"$b/keys" >positions
awk 'function par(k){return substr(k,1,length(k)-(k~/[1-8]$/?4:5))}
     FILENAME==ARGV[1]{black[$1]=($3=="b");next}
     FILENAME==ARGV[2]{s[$1]=$2;next}
     {p=par($1);if(black[par(p)]){
         if(s[$1]==1)win[p]++;else if(s[$1]==-1)lose[p]++;
         else {gaps[p]++;last[p]=$1}
     }}
     END{for(p in last)if(!lose[p]&&win[p]&&gaps[p]==1)print win[p],last[p],p}' \
     positions "$b/leaves2.sign" "$b/children2" |sort -k1,1nr -k2,2 >cases
cut -d' ' -f2 cases >todo
cut -d' ' -f3 cases >moves
if [[ $6 == search ]];then
    "$w/check" --positions <todo |awk '$3!="b"{exit 1}{print $0"\t1"}' >tasks
    "$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/gpu" 58000000 <tasks
    cp gpu/proofs.tsv device
    : >native
    i=0
    while read -r key;do
        ((++i))
        "$w/jobs/split" "$key" black 34200000 14 6 3 "$i.gaps" >"$i.partial" 2>>trace
        awk -v k="$key" '$1==k' "$i.partial" >>native
    done <todo
else
    cmp cases "$d/cases"
    for f in native device;do zstd -qdc "$d/$f.zst" >"$f";done
fi
dual(){
   : >"$1.sign"
   if [[ -s $1 ]];then
       "$w/check" <"$1" >"$1.sign"
       "$w/bits" <"$1" |cmp - "$1.sign"
   fi
}
for f in native device;do
    dual "$f"
    awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)||seen[$1]++{exit 1}' todo "$f.sign"
done
cat "$b/leaves2" native device >pool
"$w/combine" moves pool >decided
dual decided
cat "$b/leaves1" decided >children
"$w/combine" "$b/keys" children >solved
dual solved
wc -l todo native device decided solved
touch COMPLETE
