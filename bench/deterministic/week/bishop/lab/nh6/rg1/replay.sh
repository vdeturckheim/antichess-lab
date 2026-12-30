#!/usr/bin/env bash
# Replay each win after both move orders. No table exit is accepted.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIR" >&2;exit 2; }
w=$(realpath "$1");white=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$3";cd "$3"
base=xc2c4b7b5c4b5d7d6b5b6c7b6g2g4c8g4f2f3g4f3g1f3g7g5f3g5h7h5g5f7e8f7
first=${base}e1f2g8h6h1g1
second=${base}h1g1g8h6e1f2
printf '%s\n' "$first" "$second" |"$w/check" --positions >boards
[[ $(wc -l <boards) == 2 && $(cut -f2 boards|sort -u|wc -l) == 1 ]]
zstd -qdc "$d/trees.zst" >source
cut -f1 source|cmp - "$d/short"
mkdir graphs
i=0
for k in "$first" "$second";do
    echo "$k"|"$w/check" --positions|"$w/expand"|cut -f1|sort >"$k.legal"
    [[ $(wc -l <"$k.legal") == 26 ]]
    awk -F'\t' -v old="$first" -v new="$k" 'BEGIN{OFS=FS}
        index($1,old)!=1 || length($1)!=length(old)+4 {exit 1}
        {print new substr($1,length(old)+1),$2}' source >>trees
    for m in f7g6g1g6 f7g8g1g8 h6g8g1g8;do
        ((i+=1))
        u=$k${m:0:4}
        echo "$u"|"$w/check" --positions|"$w/expand"|cut -f1|cmp - <(echo "$k$m")
        zstd -qdc "$d/$m/win.zst" >"graphs/$i.dag"
        printf '%s\t1\n' "$k$m" >>manifest
        awk -v k="$k$m" -v src="$first$m" 'BEGIN{OFS="\t"}
            NF!=6||$1!=src||$2!=-1{exit 1}{$1=k;print}END{if(NR!=1)exit 1}' "$d/$m/verify" >>expected
        echo "$u" >>answers
    done
done
"$w/check" <trees >sign
"$w/bits" <trees|cmp - sign
awk 'NF!=3||$2!=1{exit 1}{print $1}END{if(NR!=36)exit 1}' sign >>answers
for v in verify verifybits;do "$white/$v" graphs <manifest|cmp - expected;done
for k in "$first" "$second";do
    grep "^$k" answers|sort -u >"$k.won"
    [[ $(wc -l <"$k.won") == 21 ]]
    comm -13 "$k.legal" "$k.won" >wrong
    [[ ! -s wrong ]]
    comm -23 "$k.legal" "$k.won" >>gaps
done
cut -c78- gaps|sort|uniq -c >gapCounts
cmp - gapCounts <<'EXPECTED'
      2 b6b5
      2 d8e8
      2 f8g7
      2 h8g8
      2 h8h7
EXPECTED
echo 'PASS 21/26 White wins under both histories'
