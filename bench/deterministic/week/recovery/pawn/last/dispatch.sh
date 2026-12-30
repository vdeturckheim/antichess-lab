#!/usr/bin/env bash
# Prepare two unresolved White-to-move histories per rank under 7...Qxg2.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
rank=$3
[[ $rank =~ ^[0-3]$ ]]
mkdir "$out"
cd "$out"
root=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5g2
case $rank in
    0) pair=(f1g2g8h6 e8f8g2f1);;
    1) pair=(f1g2a7a6 f1g2c8b7);;
    2) pair=(f1g2g7g5 f1g2h7h6);;
    3) pair=(e8f8g2f2 e8f8g2h2);;
esac
printf '%s\n' "$root"f1g2 "$root"e8f8 |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
cat "$p/../bg2/trees.sign" "$p/../xf8/sign" |cut -f1 |sort >covered
comm -23 legal covered >gaps
[[ $(wc -l <legal) == 25 && $(wc -l <gaps) == 8 ]]
printf "$root%s\n" "${pair[@]}" >assigned
[[ $(grep -Fxc -f assigned gaps) == 2 ]]
cut -c10- assigned >tracks
gzip -dc "$p"/{bishop,pawns}.gz "$p"/../xf8/{white,black}.gz |
    awk 'NR==FNR{keys[$1];next}substr($1,1,65) in keys &&
        (!($1 in proof)||length($0)<length(proof[$1])){proof[$1]=$0}
        END{for(k in proof)print proof[k]}' assigned - |sort >trees
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
"$w/book" checked.db add <trees
"$w/book" checked.db check
while read -r k;do
    mkdir "$k"
    awk -v root="$k" 'index($1,root)==1{print $1,0}' sign >"$k/white.plan"
    [[ -s $k/white.plan ]]
    PRIOR_GRAPH="$k/white.plan" "$w/repair" checked.db "$k" white 0 1 16 "$(($(date +%s)+90))" "$k/initial"
    cat "$k/initial/report"
done <assigned
touch PREPARED
