#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
w=$(realpath "$1")
owner=$(realpath "$2")
cd "$3"
test -e COMPLETE
mkdir more;cd more
awk 'FILENAME==ARGV[1]{s[$1]=$2;next}
    {m=substr($1,70,13);n[m]++;b[m]+=s[$1]==1;w[m]+=s[$1]==-1}
    END{for(m in n)print m,n[m],b[m],w[m],n[m]-b[m]-w[m]}' ../replies.sign ../replies |sort >scores
awk 'FILENAME==ARGV[1] {if($2<=5&&!$4&&$5<=2)pick[$1]=1;next}
    FILENAME==ARGV[2]{s[$1];next}
    substr($1,70,13) in pick && !($1 in s)' scores ../replies.sign ../replies >gaps
expand(){
    "$w/check" --positions |"$w/expand"|cut -f1|sort -u
}
expand <gaps >eleven
expand <eleven >twelve
wc -l gaps eleven twelve
"$w/check" --positions <twelve |awk '$3!="b"{exit 1}{print $0"\t1"}' >tasks
SCOUT_POLICY=counter128 SCOUT_PARENTS=0 "$w/scout" "$owner" "$w/check" "$w/bits" gpu 96000,480000,3600000 <tasks >gpu.log
"$w/check" <gpu/proofs.tsv >signs
"$w/bits" <gpu/proofs.tsv|cmp - signs
cat ../all.trees gpu/proofs.tsv >merged
cat ../replies twelve >graph
JOIN_COUNTER=1 JOIN_SELECT=1 "$w/join" --forest "$(cat ../key)" graph merged arms <../roots >manifest
"$w/verify-dag" arms <manifest >wins
"$w/verify-dag-bits" arms <manifest |cmp - wins
awk 'NF!=6||$2!=1{exit 1}END{if(!NR)exit 1}' wins
awk '$2{print $1}' manifest|cmp - <(cut -f1 wins)
awk 'NR==FNR{s[$1]=$2;next}$2&&!s[$1]{print "added",substr($1,70)}' ../manifest manifest
touch COMPLETE
