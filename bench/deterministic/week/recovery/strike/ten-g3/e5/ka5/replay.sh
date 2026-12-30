#!/usr/bin/env bash
# Check all reported frontiers, then replay the policy under both move orders.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?path to built week tools}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$d"
start=$(cat root)
[[ "$start" == *b6a5d2c3g8e7 ]]
swap=${start%????????????}g8e7d2c3b6a5
printf '%s\n' "$start" "$swap" | "$w/check" --positions | cut -f2- > "$tmp/start"
test "$(sort -u "$tmp/start" | wc -l)" -eq 1
test "$(wc -l < "$tmp/start")" -eq 2
awk -v root="$start" 'NF!=1 || seen[$1]++ {exit 1} {print root $1}' routes |
    "$w/check" --positions | "$w/expand" | cut -f1 | sort >"$tmp/legal"
cut -f1 manifest | sort | cmp - "$tmp/legal"
awk 'NF!=2 || $2!~/^[01]$/ || seen[$1]++ {exit 1}
     $2==1 {print $1}' manifest | cmp - <(cut -f1 sign.tsv)
# Each winning stream contains exactly the signed number of choices.
# Keep the original manifest row numbers, including gaps with no file.
awk 'NR==FNR {if ($2==1)row[++n]=NR;next}
     NF!=6 || $2!=1 || $5<1 {exit 1}
     {print row[FNR],$5}
     END {if(FNR!=n || !n)exit 1}' manifest sign.tsv >"$tmp/sizes"
zstd -qdc proofs.zst | awk -v dir="$tmp" '
    NR==FNR {row[NR]=$1;size[NR]=$2;n=NR;next}
    {if(!left){if(++i>n)exit 1;left=size[i];file=dir "/" row[i] ".dag"}
     print >file;if(!--left)close(file)}
    END {if(i!=n || left)exit 1}
' "$tmp/sizes" -
for order in "$start" "$swap"; do
    for f in manifest sign.tsv; do
        sed "s/^$start/$order/" "$f" > "$tmp/$f"
    done
    for tool in verify-dag verify-dag-bits; do
        "$w/$tool" "$tmp" < "$tmp/manifest" > "$tmp/$tool"
        cmp "$tmp/$tool" "$tmp/sign.tsv"
    done
done
# After the Black king sacrifice a third ordering reaches the same
# position on move 19. Reuse only the applicable streams in that branch.
src=${start}g3g4a5b4c3b4h8d8
dst=${start%????}a5b4c3b4g8e7g3g4h8d8
printf '%s\n' "$src" "$dst" | "$w/check" --positions | cut -f2- > "$tmp/root19"
test "$(sort -u "$tmp/root19" | wc -l)" -eq 1
test "$(wc -l < "$tmp/root19")" -eq 2
mkdir "$tmp/subset"
awk -v src="$src" -v dst="$dst" 'index($1,src)==1 && $2{print NR,dst substr($1,length(src)+1)}' manifest |
    while read -r i key; do
        n=$(("${n:-0}" + 1))
        ln "$tmp/$i.dag" "$tmp/subset/$n.dag"
        printf '%s\t1\n' "$key"
    done >"$tmp/subset/manifest"
sed -n "s/^$src/$dst/p" sign.tsv >"$tmp/subset/sign"
for tool in verify-dag verify-dag-bits; do
    "$w/$tool" "$tmp/subset" < "$tmp/subset/manifest" > "$tmp/subset/$tool"
    cmp "$tmp/subset/$tool" "$tmp/subset/sign"
done
awk -v start="$start" '{k=substr($1,length(start)+1,length($1)-length(start)-4);n[k]++;w[k]+=$2;if(!$2)g[k]=g[k]" "substr($1,length($1)-3)}
     END{for(k in n)print k,w[k] "/" n[k],g[k]}' manifest |sort
echo "$(wc -l <sign.tsv) Black strategies verified under both move orders."
echo "$(wc -l <"$tmp/subset/sign") strategies also verified after the alternate rook line."
# Check the counterplay too. These are White wins under alternatives
# to the two moves on which Black still has to produce a strategy.
position=${start}g3g4a5b4c3b4h8d8g4g5e7g6e3e4
black=${position}d8d2c1d2
printf '%s\n' "$position" "$black" | "$w/check" --positions | "$w/expand" |
    cut -f1 | sort > "$tmp/ref"
printf '%s\n' "$position"{d8d2,h7h5,h7h6} "$black"{g6e7,g6f4,g6h8,h7h5,h7h6} |
    sort >"$tmp/except"
test "$(wc -l <"$tmp/ref")" -eq 42
comm -23 "$tmp/ref" "$tmp/except" |cmp - <(cut -f1 counters.tsv)
zstd -qdc counters.zst > "$tmp/trees"
for order in "$start" "$swap"; do
    for tool in check bits; do
        sed "s/^$start/$order/" "$tmp/trees" | "$w/$tool" |
            cmp - <(sed "s/^$start/$order/" counters.tsv)
    done
done
awk '$2!=1{exit 1} END{if(NR!=34)exit 1}' counters.tsv
echo "34 White wins verified under both move orders."
