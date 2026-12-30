#!/usr/bin/env bash
# Replay all twenty complete Black wins from their own prefixes.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
key=$(bash "$here/start.sh")
zstd -dc "$here/proofs.zst" >proofs
for t in check bits;do
    "$bin/$t" <proofs >"$t.tsv"
    cmp "$t.tsv" "$here/verified.tsv"
done
awk '$2!=1{exit 1}{print $1}END{if(NR!=20)exit 1}' check.tsv >keys
"$bin/check" --positions <keys |awk '$3!="b"{exit 1}END{if(NR!=20)exit 1}'
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1|sort; }
kids "$key" >all
printf '%s\n' "${key}d2c2" "${key}d2c3" "${key}h4f4" |sort >open
{ head -19 keys;cat open; }|sort -u|cmp - all
[[ $(wc -l <all) == 22 ]]
[[ $(kids "${key}d2c2") == "${key}d2c2h6c1" ]]
[[ $(kids "${key}d2c3") == "${key}d2c3h6c1" ]]
[[ $(kids "${key}h4f4") == "${key}h4f4h6f4" ]]
[[ $(tail -1 keys) == "${key}d2c2h6c1c2c1" ]]
{ echo "${key}d2c2h6c1a1c1";tail -1 keys; }|sort|cmp - <(kids "${key}d2c2h6c1")
[[ $(kids "${key}d2c3h6c1") == "${key}d2c3h6c1a1c1" ]]
printf '%s\n' "${key}d2c2h6c1a1c1" "${key}d2c3h6c1a1c1" "${key}h4f4h6f4" >next
cmp next "$here/next"
echo 'Black wins after 19 of 22 White choices. Three continuations remain.'
# The delayed king moves after 26.Rf4 Bxf4 have their own 13 replies.
r=${key}h4f4h6f4
zstd -dc "$here/rf4.zst" >later
for t in check bits;do
    "$bin/$t" <later >"$t.later"
    cmp "$t.later" "$here/rf4.tsv"
done
awk 'NR<=11&&$2!=1{exit 1} NR==12&&$2!=-1{exit 1}{print $1}END{if(NR!=12)exit 1}' check.later >rf4.keys
"$bin/check" --positions <rf4.keys|awk 'NR<12&&$3!="b"{exit 1} NR==12&&$3!="w"{exit 1}'
{ head -11 rf4.keys;echo "${r}d2c2";echo "${r}d2c3"; }|sort -u >children
[[ $(wc -l <children) == 13 ]]
kids "$r"|cmp - children
[[ $(kids "${r}d2c2") == "${r}d2c2f4c1" ]]
[[ $(kids "${r}d2c3") == "${r}d2c3f4c1" ]]
[[ $(tail -1 rf4.keys) == "${r}d2c2f4c1c2c1g3g2" ]]
printf '%s\n' "${r}d2c2f4c1a1c1" "${r}d2c2f4c1c2c1"|cmp - <(kids "${r}d2c2f4c1")
[[ $(kids "${r}d2c3f4c1") == "${r}d2c3f4c1a1c1" ]]
{ head -2 next;echo "${r}d2c2f4c1a1c1";echo "${r}d2c3f4c1a1c1"; } >rooks
cmp rooks "$here/rooks"
echo 'After 26.Rf4 Bxf4, Black wins after 11 of 13 choices. Four rook recaptures remain across both move orders.'
