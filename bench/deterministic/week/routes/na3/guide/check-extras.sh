#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: check-extras.sh WEEK_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
tools=$(realpath "$1")
mkdir -- "$2"
cd "$2"
zstd -qdc "$d"/components/*/survey.zst >survey
cat "$d"/components/*/small >small
zstd -qdc "$d"/results/*/king.zst >king
a=$(head -1 "$d/../tips.txt" | cut -c1-117)
b=$(tail -1 "$d/../tips.txt" | cut -c1-117)
awk -v a="$a" -v b="$b" 'index($1,a)!=1{exit 1} {print b substr($0,length(a)+1)}' king >ep
for f in survey small king ep; do
    "$tools/check" <"$f" >"$f.sign"
    "$tools/bits" <"$f" |cmp - "$f.sign"
    echo "$f $(wc -l <"$f.sign")"
done
[[ $(wc -l <survey.sign)==193 && $(wc -l <king.sign)==297 ]]
cut -c118- king.sign | cmp - <(cut -c118- ep.sign)
awk 'length($1)==121{if($2!=1)exit 1; print substr($1,118)}' king.sign |sort >wins
printf '%s\n' a8b8 a8d8 g8e7 |cmp - wins
for key in "$a" "$b";do
    echo "$key"|"$tools/check" --positions|"$tools/expand"|cut -f1|cut -c118-|sort >all
    [[ $(wc -l <all) == 19 ]]
    { cat wins; echo g8f6; } |sort >verified
    comm -23 all verified >remaining
    [[ $(wc -l <remaining) == 15 ]]
done
echo 'Four White wins including the separately checked 15...Nf6 graph. Fifteen open.'
