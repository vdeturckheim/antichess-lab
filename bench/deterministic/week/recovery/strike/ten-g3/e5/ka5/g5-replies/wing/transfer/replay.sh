#!/usr/bin/env bash
# Rebase Black trees after two different move orders, then verify each one.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
s=$d/../split
mkdir "$2"
cd "$2"
from=$(sed -n 3p "$s/keys")e7g6a5b6b8b6
to=$(sed -n 2p "$s/keys")b8b6g5g6e7g6
[[ ${from%????????????????} == "${to%????????????????}" && $from != "$to" ]]
printf '%s\n' "$from" "$to" >heads
"$w/check" --positions <heads >positions
awk -F'\t' 'NR==1{f=$2} $2!=f{exit 1} END{if(NR!=2 || !f)exit 1}' positions
awk -v src="$from" 'index($1,src)==1' "$s/3.tsv" >source.tsv
awk -v dest="$to" -v start="$((${#from}+1))" '{print dest substr($0,start)}' source.tsv >target.tsv
cat source.tsv target.tsv >both.tsv
"$w/check" <both.tsv >signed
"$w/bits" <both.tsv |cmp - signed
awk '$2!=1{exit 1} END{if(NR!=32)exit 1}' signed
cut -f1 signed|sort -u >covered
[[ $(wc -l <covered) == 32 ]]
while read -r root;do
    printf '%s\n' "$root" | "$w/check" --positions | "$w/expand" |cut -f1|sort >legal
    [[ $(wc -l <legal) == 17 ]]
    [[ $(comm -12 legal covered |wc -l) == 16 ]]
    comm -23 legal covered >gap
    [[ $(cat gap) == "${root}c1d2" ]]
    echo "${root}c1d2" >>gaps
    for move in d8d2 a2d2;do
        "$w/check" --positions <gap | "$w/expand" |cut -f1 >next
        [[ $(cat next) == "$(cat gap)$move" ]]
        mv next gap
    done
    cat gap >>targets
done <heads
head -1 gaps |cmp - "$s/3.gaps"
"$w/check" --positions <targets >target-positions
awk -F'\t' 'NR==1{f=$2} $2!=f{exit 1} END{if(NR!=2 || !f)exit 1}' target-positions
echo 'Each history has 16 verified Black wins in 17 choices. See targets for both forced continuations.'
# Retain White's refutations too, without mixing their signs with the
# earlier Black wins.
gzip -dc "$d/white.tsv.gz" >white-source.tsv
read -r a <targets
while read -r b; do
    awk -v src="$a" -v dest="$b" 'index($1,src)!=1{exit 1}
        {print dest substr($0,length(src)+1)}' white-source.tsv
done <targets >white.tsv
"$w/check" <white.tsv >white-sign
"$w/bits" <white.tsv |cmp - white-sign
awk '$2!=1{exit 1}END{if(NR!=34)exit 1}' white-sign
cut -f1 white-sign |sort -u >white-covered
[[ $(wc -l <white-covered) == 34 ]]
while read -r root; do
    printf '%s\n' "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
    [[ $(wc -l <legal) == 22 ]]
    [[ $(comm -12 legal white-covered|wc -l) == 17 ]]
    comm -23 legal white-covered >>remaining
done <targets
cut -c190- remaining |sort -u >moves
printf '%s\n' b6b2 b6b4 b6b5 b6d6 b6f6 |cmp - moves
echo '17 of 22 Black replies after 24.Rxd2 have checked White wins in each history.'
