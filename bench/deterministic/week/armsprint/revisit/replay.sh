#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_DIRECTORY' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$2"
cd "$2"
bash "$d/../../test-policy.sh"
# Use the original 90 reply probes and 554 fourth-move probes.
awk 'NR<=644 && $2=="black"{print $7}' "$d/../../routes/shallow/search.tsv" |sort -u >old
[[ $(wc -l <old) == 554 ]]
cat "$d"/?.keys |sort >current
[[ $(wc -l <current) == 553 && $(sort -u current|wc -l) == 553 ]]
"$w/check" --positions <current |awk '$3!="b"{exit 1}END{if(NR!=553)exit 1}'
zstd -qdc "$d/exclusion.zst" >prior
cat current <(cut -f1 prior) |sort |cmp - old
for h in A B C D;do
    cut -d, -f1 "$d/$h.csv" |sort|cmp - "$d/$h.keys"
    awk '{print $1}' "$d/$h.attempts" |sort|cmp - "$d/$h.keys"
    awk -F, 'NF!=6 || $3>10400000 || $2>$3 || $5<0{exit 1}' "$d/$h.csv"
    awk 'NR==FNR{visits[$1]=$2;next}
         !($2 in visits) || visits[$2] || $3!="black" || $4!=0 || $5<=4{exit 1}
         {print $2,$3,$4,$5}' "$d/$h.attempts" "$d/$h.probe" >probe
    [[ $(wc -l <probe) == 1 ]]
    cut -d' ' -f2- "$d/$h.dispatch" |cmp - probe
done
awk '$2==0{u++}END{if(u!=485)exit 1}' "$d"/?.attempts
for h in A C;do zstd -qdc "$d/$h.zst";done >wins
cut -f1 wins|sort |cmp - <(awk -F, '$5==0{print $1}' "$d"/?.csv|sort)
# Interchanging the two White moves changes the last double push.
sed -E 's/(b1a3|b2b4)e7e6f2f4/f2f4e7e6\1/' wins >swapped
cat prior wins swapped >all
"$w/check" <all >signs
"$w/bits" <all |cmp - signs
awk '$2!=1{exit 1}END{if(NR!=5)exit 1}' signs
cmp signs "$d/verified"
awk -F, '{s+=$2;t+=$6;n+=($5==0)}END{print NR,s,t,n}' "$d"/?.csv
cat signs
