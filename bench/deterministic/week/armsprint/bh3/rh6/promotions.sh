#!/usr/bin/env bash
# Regenerate all legal responses to each deliberately selected Black sequence.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo "usage: promotions.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY" >&2;exit 2; }
w=$(realpath "$1")
v=$(realpath "$2")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$3"
cd "$3"
base=$(cat "$d/base")
echo "${base}a8c8" |"$w/check" --positions |"$w/expand"|cut -f1|sort >replies
{ cut -f1 "$d/black.sign";cat "$d/gaps"; }|sort|cmp - replies
sed 's/$/e8d7/' "$d/gaps" |"$w/check" --positions |"$w/expand"|cut -f1|sort >forced
sed 's/$/e8d7c6d7/' "$d/gaps" |sort|cmp - forced
"$w/check" --positions <forced |"$w/expand" |cut -f1 |grep -E '(d6d5|h6h5|f8g7|e7e[65]|f7f[56]|c8e8|a7a6)$'|sort >parents
test "$(wc -l <parents)" == 81
"$w/check" --positions <parents|"$w/expand"|cut -f1|sort >legal
test "$(wc -l <legal)" == 405
awk '{print $1}' "$d/probes.tsv" |sort|cmp - legal
mkdir black
zstd -qdc "$d/promote.zst" >moves
test "$(wc -l <moves)" -eq "$(awk '{s+=$5}END{print s}' "$d/promote.sign")"
exec 8<moves
i=0
while read -r k sign nodes states choices depth;do
   i=$((i+1))
   [[ "$sign" == 1 && "$choices" =~ ^[0-9]+$ ]]
   head -n "$choices" <&8 >"black/$i.dag"
   printf '%s\t1\n' "$k" >>manifest
done <"$d/promote.sign"
exec 8<&-
"$w/verify-dag" black <manifest >direct
"$w/verify-dag-bits" black <manifest|cmp - direct
cmp "$d/promote.sign" direct
cut -f1 direct|sort >won
comm -13 legal won >bad
test ! -s bad
comm -23 legal won >unknown
awk '{print substr($1,1,length($1)-5)}' unknown |sort|uniq -c|awk '$1==1{print $2}' >single
test "$(wc -l <single)" == 32
echo "$i Black wins across 81 promotion sets, 32 have just one alternative left after the Black screen"
