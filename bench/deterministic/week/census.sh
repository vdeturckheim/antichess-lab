#!/usr/bin/env bash
# Re-evaluate the ten outstanding third moves and their full decision
# surface on one worker after exchange. Always include all twelve legacy wins.
set -euo pipefail
umask 077
export LC_ALL=C
src=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
db=$PWD/pool.db
mkdir -p census
if [[ ! -d census/legacy ]];then bash "$src/final/prepare.sh" census/legacy;fi
d=$(mktemp -d census/pending.XXXXXXXX)
cd "$d"
awk '$2=="unknown"{print $1}' "$src/final/baseline.tsv" >seed
"$w/settle" "$db" seed
[[ $(wc -l <status.tsv) == 229 ]]
"$w/check" <evidence.tsv >signs
"$w/bits" <evidence.tsv|cmp - signs
awk 'FILENAME==ARGV[1]{s[$1]=$2;next}$2 && $2!=s[$1]{exit 1}' signs status.tsv
awk -F'\t' 'length($1)==21' evidence.tsv >new.tsv
awk '$2<0 && length($1)==21{print $1}' signs >refutations
awk 'FILENAME==ARGV[1]{bad[$1]=1;next}!($1 in bad)' refutations new.tsv >black.tsv
"$w/assemble" report ../legacy black.tsv >coverage.tsv
if [[ -s refutations ]];then
    echo "Refutation of this Black defense" >REFUTED
elif awk '$2=="black"{n++}END{exit n!=22}' coverage.tsv;then
    "$w/assemble" build ../legacy solution.bundle black.tsv
    "$w/assemble" verify solution.bundle
    touch SOLVED
fi
rm new.tsv black.tsv
stamp=$(date +%s)
awk -v t="$stamp" '{a+=$4;b+=$5;c+=$6;u+=($2==0)}END{
    if(a+b+c!=219||NR!=10)exit 1
    print t,a,b,c,u
}' roots.tsv >counts
zstd -q -3 -T1 --rm evidence.tsv
sha256sum coverage.tsv status.tsv roots.tsv gates.tsv counts evidence.tsv.zst >SHA256SUMS
cd ..
name="scan.$stamp.$BASHPID"
mv -T "${d#census/}" "$name"
ln -s "$name" "next.$BASHPID"
mv -Tf "next.$BASHPID" latest
cat latest/counts
