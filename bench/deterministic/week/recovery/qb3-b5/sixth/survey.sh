#!/usr/bin/env bash
# Four unfinished Black decisions after Kxd7 and Nc3.
set -euo pipefail
export LC_ALL=C
[[ $# == 5 && $2 =~ ^[0-3]$ ]]
w=$(realpath "$1");rank=$2;owner=$(realpath "$3");engine=$(realpath "$4")
mkdir "$5";cd "$5"
base=xc2c4b8c6d1b3b7b5b3b5c6b4b5d7e8d7b1c3b4a2
tails=(c3a2e7e6a2b4 c3a2e7e6c4c5 a1a2a8b8a2a7b8b2a7c7d7c7c1b2d8d2e1d2 a1a2c8a6a2a6a8b8a6a7b8b2a7c7d8c7c1b2)
k=$base${tails[rank]}
if [[ -n ${MORE:-} ]];then k+=$MORE;fi
echo "$k" >root
"$w/check" --positions <root |"$w/expand" |cut -f1|sort >choices
"$w/check" --positions <choices |"$w/expand" |cut -f1|sort >responses
"$w/check" --positions <responses |awk '$3!="b"{exit 1}{print $0"\t1"}' >tasks
SCOUT_POLICY=counter128 SCOUT_PARENTS=0 "$w/scout" "$owner" "$w/check" "$w/bits" gpu 96000,960000,6200000 <tasks >gpu.log
"$engine" 25000 12400000 graph <root >trees 2>cpu.csv
awk '!seen[$1]++' gpu/proofs.tsv trees >merged
if [[ -s merged ]];then
 "$w/check" <merged >signs
 "$w/bits" <merged|cmp - signs
else :>signs;fi
awk -v offset=${#k} 'FILENAME==ARGV[1]{s[$1]=$2;next}{m=substr($1,offset+1,4);n[m]++;b[m]+=s[$1]==1;w[m]+=s[$1]==-1}END{for(m in n)print m,n[m],b[m],w[m],n[m]-b[m]-w[m]}' signs responses|sort -k4,4n -k5,5n >scores
head -6 scores
JOIN_SELECT=1 JOIN_COUNTER=1 "$w/join" "$k" responses merged proposed >missing
if [[ -f proposed/1.dag ]];then
 printf '%s\t1\n' "$k" >manifest
 "$w/verify-dag" proposed <manifest >win
 "$w/verify-dag-bits" proposed <manifest|cmp - win
 awk -v k="$k" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' win
 cat win
fi
touch COMPLETE
