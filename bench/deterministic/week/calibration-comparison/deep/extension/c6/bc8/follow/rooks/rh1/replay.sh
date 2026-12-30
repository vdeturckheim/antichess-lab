#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
x=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4
parent=${x}a2a4g4a4
root=${parent}c1h1
later=${root}a4d4c3d4
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${root}a4d4") == "$later" ]]
kids "$root" >all
kids "$later" >second
[[ $(wc -l <all) == 27 && $(wc -l <second) == 13 ]]
awk -v r="$root" '$1=="s"{print r $2}' "$here/screen.tsv" |sort |cmp - all
awk -v r="$later" '$1=="p"{print r $2}END{print r "h7g5"}' "$here/screen.tsv" |sort |cmp - second
zstd -dc "$here/white.zst" >white
for t in check bits;do
    "$week/$t" <white >"$t.tsv"
    cmp "$t.tsv" "$here/white.tsv"
done
awk '$2!=1||seen[$1]++{exit 1}{print $1}END{if(NR!=24)exit 1}' check.tsv >won
"$week/check" --positions <won |awk '$3!="w"{exit 1}END{if(NR!=24)exit 1}'
[[ $(grep -Fxf all won |wc -l) == 19 && $(grep -Fxf second won |wc -l) == 5 ]]
echo 'White wins after 19 Black replies to 30.Rh1 and 5 replies to 31.Kxd4.'
