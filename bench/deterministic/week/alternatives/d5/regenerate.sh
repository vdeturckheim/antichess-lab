#!/usr/bin/env bash
# Repeat the retained CPU trials and combine the complete 14...Bc8 branch.
set -euo pipefail
export LC_ALL=C
unset D5_NO_SHARE
p=$(cd "$(dirname "$0")" && pwd)
jobs=$(realpath "$1")
share=$(realpath "$2")
key=$(sed -n '2p' "$p/../d4/data/joins")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
for move in f7f5 f7f6 h3d7;do
    "$jobs/split" "$key$move" white 47000000 0 0 6 gap >"$move"
done
for move in h3f1h1f1f8g7 h3f1h1f1c7c5 f7f6a2a6b7a6b1a3h3c8h1a1e8d7 \
    f7f{5,6}a2a6b7a6b1a3h3f1h1f1{a6a5,c7c5};do
    "$share" "$key$move" white 47000000 0 0 6 gap >>extra
    test ! -s gap
done
# Close 14...Bc8 by proving every reply to 15.Ra1.
side=${key}f7f6a2a6b7a6b1a3h3c8
printf '%s\n' "$side" "${side}h1a1" >parents
cat f7f5 f7f6 h3d7 extra | awk -v s="$side" 'index($1,s)==1{print >"pieces";next}{print}' >out
"$jobs/combine" parents pieces |awk -v s="$side" '$1==s' >>out
sort out >signed
gzip -dc "$p/data/white.tsv.gz"|cmp - signed
echo 'Certificates reproduced'
