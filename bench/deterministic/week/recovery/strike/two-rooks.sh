#!/usr/bin/env bash
# Both move orders must yield the same FEN and pass both checkers.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
k=$(awk 'substr($1,58,4)=="c4c5"&&$1~/e1d1$/{print $1}' "$p/../knight6/gaps.tsv")
[[ ${#k} == 133 ]]
a=${k}b3h3g2h3h8h3
b=${k}h8h3g2h3b3h3
printf '%s\n' "$a" "$b" |"$w/check" --positions >position
[[ $(cut -f2 position|sort -u|wc -l) == 1 ]]
"$w/expand" <position |cut -f1 |sort >legal
printf '%s\n' "$a"{f1h3,g1h3} "$b"{f1h3,g1h3} |sort |cmp - legal
zstd -qdc "$p/extra.zst" |awk -v a="$a" -v b="$b" 'BEGIN{OFS="\t"}
    $1==a"f1h3"{print;print b"f1h3",$2}' >pair
"$w/check" <pair >sign
"$w/bits" <pair |cmp - sign
printf '%s\t1\t9\n' "${a}f1h3" "${b}f1h3" |cmp - sign
comm -23 legal <(cut -f1 sign|sort) >other
cat sign
