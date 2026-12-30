#!/usr/bin/env bash
set -euo pipefail
umask 077
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
c++ -std=c++23 -O3 "$here/assemble.cpp" -o "$tmp/assemble"
c++ -std=c++23 -O3 "$here/fixture.cpp" -o "$tmp/fixture"
cd "$tmp"
bash "$here/prepare.sh" legacy
./assemble report legacy >status.tsv
cmp "$here/baseline.tsv" status.tsv
awk -F'\t' '$2=="black"{wins++;nodes+=$4;if($3=="dag")dag++}
           $2=="unknown"{missing++}
           END{exit NR!=22 || wins!=12 || nodes!=799519 || dag!=11 || missing!=10}' status.tsv
awk -F'\t' '$2=="unknown"{print substr($1,2)}' status.tsv | sort >unknown
awk -F'\t' '$1!~/f2f3$/{print $1}' "$here/../../../c4root/d6.tsv" | sort >expected
cmp unknown expected
# Reuse 3.f3 from a TSV book instead of a loose JSON strategy.
f3=xc2c4b7b5c4b5d7d6f2f3
mv "legacy/$f3.json" f3.json
awk -v key="$f3" '{print key"\t"$0}' f3.json >book.tsv
./assemble report legacy book.tsv >via-book.tsv
cmp status.tsv via-book.tsv
mv f3.json "legacy/$f3.json"
if ./assemble report legacy book.tsv >stdout 2>stderr;then exit 1;fi
grep -q 'duplicate arm' stderr
if ./assemble build legacy full.bundle >stdout 2>stderr;then exit 1;fi
grep -q 'missing arms' stderr
[[ ! -e full.bundle && ! -s stdout ]]
gzip -dc "$here/../../../c4root/plus/c2c4e7e5.json.gz" >white.json
./fixture legacy
cmp small.bundle book.bundle
if ./assemble verify small.bundle >stdout 2>stderr;then exit 1;fi
grep -q 'incorrect route' stderr
echo "OK: legacy replay, mixed-format assembly, missing coverage, repetition, clock and EP guards"
