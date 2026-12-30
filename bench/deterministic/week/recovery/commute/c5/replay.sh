#!/usr/bin/env bash
# Replay the explicitly played histories. The safety certificate admits
# cycles and is never handed to an assembler for finite wins.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
if (($#!=3));then echo "usage: replay.sh WEEK_BIN POLICY_BIN NEW_DIRECTORY" >&2; exit 1;fi
w=$(realpath "$1")
s=$(realpath "$2")
mkdir "$3"
cd "$3"
source "$d/../plans.sh"
cmp leaders "$d/../open.keys"
root=${P}$tail
post=${root}h7h2h1h2
kg=${post}f8g7
ra=${post}a7a3
children(){
    "$w/check" --positions |"$w/expand" |cut -f1|sort
}
# Check the mandatory captures between 15.c5 and Black's sixteenth move.
echo "$root" |children|cmp - <(echo "${root}h7h2")
echo "${root}h7h2"|children|cmp - <(echo "$post")
echo "$ra"|children >captures
printf '%s\n' "${ra}"{b1a3,b2a3}|cmp - captures
children <captures >legal
gzip -dc "$d/ra3.tsv.gz" >source
"$w/check" <source >source.sign
"$w/bits" <source|cmp - source.sign
cut -f1 source.sign |sort >certified
comm -13 legal certified|cmp - /dev/null
comm -23 legal certified >uncovered
printf '%s\n' "${ra}b1a3"{c7c6,e7c8} "${ra}b2a3"{c7c6,e7c6,e7c8,f8e8,f8f7,f8g7,f8g8}|cmp - uncovered
# A legal history match is always tested anew.
awk -F'\t' -v a="$P" -v b="$Pb" -v c="$Dc" '{
    if(index($1,a)!=1)exit 1
    print
    print b substr($1,length(a)+1) "\t" $2
    print c substr($1,length(a)+1) "\t" $2
}' source >all
"$w/check" <all >all.sign
"$w/bits" <all |cmp - all.sign
awk '$2!=1{exit 1}{n+=$3}END{if(NR!=39)exit 1;print NR,"White wins,",n,"nodes"}' all.sign
echo "$kg"|cmp - "$d/history"
zstd -qdc "$d/policy.zst" >policy
for checker in mail bits; do
    "$s/$checker" "$kg" <policy >"$checker.result"
    cmp "$d/stats" "$checker.result"
done
echo "16...Kg7, White non-loss"
cat mail.result
