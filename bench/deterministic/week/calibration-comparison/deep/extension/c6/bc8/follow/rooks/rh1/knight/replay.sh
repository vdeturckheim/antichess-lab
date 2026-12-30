#!/usr/bin/env bash
# Verify all proposed outcomes, then account for each unresolved history.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(sed -n '2p' "$here/../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1
ng=${root}a4h4h1h4h7g5
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${root}a4h4") == "${root}a4h4h1h4" ]]
zstd -dc "$here/proofs.zst" >trees
for c in check bits;do
    "$week/$c" <trees >"$c.tsv"
    cmp "$c.tsv" "$here/verified.tsv"
done
awk '$2!=1&&$2!=-1{exit 1}seen[$1]++{exit 1}{print $1}' check.tsv >keys
"$week/check" --positions <keys >positions
paste check.tsv positions |awk '$1!=$4 || ($2==1 && $6!="b") || ($2==-1 && $6!="w"){exit 1}'
[[ $(wc -l <keys) == $(wc -l <positions) ]]
: >used
: >pending
while read -r moves cap pn dn reused expanded slots proved open rest;do
    [[ "$moves" != suffix ]] || continue
    k=$root$moves
    echo "$k" |"$week/check" --positions |awk '$3!="w"{exit 1}END{if(NR!=1)exit 1}'
    if [[ $k != "$ng" ]];then grep -Fxq "${k%????}" "$here/gaps";fi
    if grep -Fxq "$k" keys;then
        [[ $proved == 1 && $open == 0 ]]
        echo "$k" >>used
    else
        kids "$k" >all
        grep -Fxf keys all >won || :
        grep -Fxf "$here/gaps" all >openkeys || :
        [[ $(wc -l <won) == "$proved" && $(wc -l <openkeys) == "$open" ]]
        sort won openkeys |cmp - all
        cat won >>used
        cat openkeys >>pending
    fi
done <"$here/search.tsv"
sort used |cmp - <(sort keys)
sort pending |cmp - <(sort "$here/gaps")
awk -v k="$ng" 'index($1,k)==1 && length($1)==length(k)+4{print $1}
    $1==k "h4e4g5e4"{print k "h4e4"}' check.tsv >won32
[[ $(wc -l <won32) == 15 ]]
for m in c3d3 h4h1 h4h2 h4h3;do echo "$ng$m";done >open32
sort won32 open32 |cmp - <(kids "$ng")
echo 'Black wins after 15 of 19 replies to 31...Ng5. Kd3, Rh1, Rh2 and Rh3 are unresolved here.'

for m in c3d3c8d7 h4h1g5f3;do
    key=$ng$m
    awk -v k="$key" 'index($1,k)==1 && length($1)==length(k)+4{print $1}
        $1==k "c3d4f3d4"{print k "c3d4"}' check.tsv >won33
    if [[ $m == c3d3c8d7 ]];then
        printf '%s\n' "${key}h4h2" "${key}h4h3" >open33
    else
        printf '%s\n' "${key}h1e1" "${key}h1g1" "${key}h1h2" "${key}h1h4" >open33
    fi
    [[ $(kids "$key" |wc -l) == 19 ]]
    sort won33 open33 |cmp - <(kids "$key")
done
echo 'The next level covers 17/19 after 32.Kd3 Kd7 and 15/19 after 32.Rh1 Nf3.'
