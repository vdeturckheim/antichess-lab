#!/usr/bin/env bash
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
g=$(realpath "$1")
b=$(realpath "$2")
dir=$(realpath "$3")
out=$(realpath -m "$4")
mkdir "$out"
cd "$out"
mkdir tables
# Pin the exact subset. Other available tables can change move ordering.
while read -r _ name;do ln -s "$dir/$name" "tables/$name";done <"$p/tables.sha256"
(cd tables;sha256sum --quiet -c "$p/tables.sha256")
export WDL=$PWD/tables
cut -f1 "$p/manifest" >keys
"$g" 19000000 complete white <keys >stats
cut -f1,2 stats |cmp - "$p/manifest"
gzip -dc "$p/../../pawn/kd2/endgame/proof.gz" |cmp - complete/1.dag
for t in verify verifybits;do
    "$b/$t" complete <"$p/manifest" |cmp - "$p/sign"
done
"$g" 1 limited white <keys >short 2>limited.log
[[ $(cut -f2 short) == 0 && ! -e limited/1.dag ]]
cat stats
