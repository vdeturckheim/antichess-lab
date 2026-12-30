#!/usr/bin/env bash
# Offline. Neither certificates nor checkers consult any tablebase.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
[[ $# == 1 ]] || { echo 'usage: replay.sh NEW_DIRECTORY' >&2; exit 2; }
mkdir "$1"; cd "$1"
mkdir moves
# One @ followed by one opening history starts each decision stream.
zstd -dc "$here/moves.zst" | awk '
 /^@/ {
   if (n) close(out)
   k=substr($0,2)
   if (k !~ /^x[a-h1-8nbqrk]+$/ || seen[k]++) exit 1
   print k "\t1" >"manifest"
   out="moves/" (++n) ".dag"
   printf "" >out
   next
 }
 !n || !/^[a-h][1-8][a-h][1-8][nbqrk]?$/ {exit 1}
 {print >out}
 END {if (!n) exit 1}'
cut -f1 "$here/sign.tsv" |cmp - <(cut -f1 manifest)
for name in verify verifybits; do
    "${CXX:-g++}" -I"$repo" -std=c++23 -O3 "$week/bridge/$name.cpp" -o "$name"
    /usr/bin/time -f "%e %M" -o "$name.time" "./$name" moves <manifest >"$name.tsv"
    cmp "$name.tsv" "$here/sign.tsv"
done
awk 'NF!=6 || $2!=1 {exit 1} END {if(!NR)exit 1;print NR " accepted Black wins"}' verify.tsv
# Two independent engines must reject a cut stream.
awk '$5>2{print NR;exit}' verify.tsv >id
id=$(cat id)
sed -n "${id}p" manifest >single
mkdir cut
sed '$d' "moves/$id.dag" >cut/1.dag
for name in verify verifybits; do
    if "./$name" cut <single >"cut/$name.out" 2>"cut/$name.err";then
        echo 'accepted truncated certificate' >&2; exit 1
    fi
done
