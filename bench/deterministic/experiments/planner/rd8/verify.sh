#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
audit=$(realpath "$2")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
k=xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7f2f3h7h2h1h2b7f3e2f3b8c6b5c6d8c8f1a6c8a6h2h6g8h6b2b3a6a2a1a2a8d8a2a7
gzip -dc "$d/fresh.tsv.gz" >book
"$b/check" <book >signs
"$audit" <book |cmp - signs
awk -v k="$k" '
    {if(++seen[$1]!=1 || index($1,substr(k,1,85))!=1)exit 1
     if(index($1,substr(k,1,97))==1)rd++
     else if(index($1,substr(k,1,85)"a6c6")!=1)exit 1
     n+=$3}
    END{if(NR!=11147 || n!=436719 || rd!=11008)exit 1}' signs
echo "$k" >root
"$b/frontier" root |awk 'length($1)==105{n++}END{if(n!=15)exit 1}'
awk -v k="$k" 'index($1,k)==1 && length($1)==105{
    if($2!=1)exit 1
    print substr($1,102)
}' signs |sort |cmp - <(printf 'd8b8\nd8c8\nd8d7\ne8d7\n')
"$b/frontier" root book >routes
awk -v k="$k" '
    {if ($2!=k || $5!=1 || $1!=$3"a7c7" || ++seen[$3]!=1)exit 1
     move=substr($3,102)
     if ($4!=(move=="d8a8" || move=="h6g4"))exit 1}
    END{if(NR!=11)exit 1}' routes
printf '%s\n' "${k}d8a8a7c7h6g4f3g4" "${k}h6g4a7c7d8a8f3g4" >both
"$b/check" --positions <both >positions
[[ $(cut -f2 positions |sort -u |wc -l) == 1 ]]
cut -f2 positions |head -1
# Store one move order. Restore the alternate order, then independently
# replay every history before using any score or covered-reply count.
a=$(head -1 both)
z=$(tail -1 both)
gzip -dc "$d/shared.tsv.gz" >shared
awk -v a="$a" -v z="$z" 'index($1,a)!=1{exit 1}{print z substr($0,length(a)+1)}' shared >alt
for arm in shared alt;do
    "$b/check" <"$arm" >"$arm.signs"
    "$audit" <"$arm" |cmp - "$arm.signs"
    awk '{if(++n[$1]!=1)exit 1;s+=$3}END{if(NR!=19255||s!=714888)exit 1}' "$arm.signs"
done
cut -c118- shared.signs |cmp - <(cut -c118- alt.signs)
for prefix in "$a" "$z";do
    arm=shared
    if [[ $prefix == "$z" ]];then arm=alt;fi
    printf '%s\n' "${prefix}g7g5c7e7" "${prefix}e8d8c7e7" "${prefix}g7g5c7e7f8e7c6c7" >three
    "$b/frontier" three "$arm" >branches
    awk '{print substr($1,118),$4,$5}' branches |grep -E '^(g7g5c7e7f8e7.... |e8d8c7e7d8e7.... |g7g5c7e7f8e7c6c7a8b8)' |sort |cmp - "$d/expected"
done
gzip -dc "$d/two.tsv.gz" >two
"$b/check" <two >two.signs
"$audit" <two |cmp - two.signs
printf '%s\n' "${a}g7g5c7e7f8e7c1a3a8a3b1a3" "${a}g7g5c7e7f8e7c6c7a8b8c7b8k" >target
"$b/frontier" target two |awk '$5<6{print substr($1,130),$4,$5}' |sort |cmp - "$d/two.gaps"
# Test whether the four deeper searches changed the specific decisions.
gzip -dc "$d/wide.tsv.gz" >wide
"$b/check" <wide >wide.signs
"$audit" <wide |cmp - wide.signs
awk 'FILENAME==ARGV[1]{if($1!="c6c7a8b8c7b8kf7f5g4f5")goal[$1]=1;next}
    {if(++seen[$1]!=1 || substr($1,130) in goal)exit 1;n+=$3}
    END{if(length(goal)!=13 || FNR!=84556 || n!=2876251)exit 1}' "$d/two.gaps" wide.signs
"$b/frontier" target wide |awk '$5<6{print substr($1,130),$4,$5}' |sort |cmp - "$d/two.gaps"
awk -F, 'NR>1{if($7!=0)exit 1;n+=$3;s+=$4}END{if(NR!=25||n!=136648||s!=51761)exit 1}' "$d/wide.csv"
# Explore other defenses to 17.c7 in both lines. Exclude the Rb8
# promotion already considered above. Ra6 leaves exactly two gaps.
printf '%s\n' "${a}g7g5c7e7f8e7c6c7" "${a}e8d8c7e7d8e7c6c7" >c7
"$b/frontier" c7 shared |awk '$5<=2 && substr($3,134)!="a8b8" {
    if(substr($3,134)=="a8a6"){if($4!=19 || $5!=2)exit 1;n++}
    print $1
} END{if(n!=2)exit 1}' >goals
gzip -dc "$d/alternatives.tsv.gz" >alternatives
"$b/check" <alternatives >secondary
"$audit" <alternatives |cmp - secondary
awk 'FILENAME==ARGV[1]{goal[$1]=1;next}
    {if(++seen[$1]!=1 || $1 in goal)exit 1;n+=$3}
    END{if(length(goal)!=8 || FNR!=64783 || n!=2585769)exit 1}' goals secondary
awk -F, 'NR>1{if($7!=0)exit 1;n+=$3;s+=$4}END{if(NR!=29||n!=106603||s!=50055)exit 1}' "$d/alternatives.csv"
echo PASS
