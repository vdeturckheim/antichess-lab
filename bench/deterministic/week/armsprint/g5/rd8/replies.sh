#!/usr/bin/env bash
# Independently enumerate the thirteen Black options and check the small win.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replies.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$2"
cd "$2"
k=$(head -1 "$d/sign" |cut -c1-117)
echo "$k"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
[[ $(wc -l <legal) == 13 ]]
cut -d, -f1 "$d/screen.csv" |sort|cmp - legal
"$w/check" <"$d/rb8" >small
"$w/bits" <"$d/rb8" |cmp - small
cmp small "$d/small"
sed 's/c8d8$/c8b8/' <(cut -f1 "$d/sign") |cmp - <(cut -f1 small)
awk '$2!=1{exit 1}END{if(NR!=2)exit 1}' small
grep -Fxq "${k}c8b8" legal
grep -Fxq "${k}c8d8" legal
cut -f2- small
