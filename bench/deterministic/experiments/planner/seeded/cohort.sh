#!/usr/bin/env bash
# Repeat the recovered D checkpoint comparison on a machine retaining it.
# Usage: cohort.sh CHECK_DIR SEEDED_DIR J39_DIR BISHOP_POS NEW_DIR
set -euo pipefail
export LC_ALL=C BISHOP_FILTER=0
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
exe=$(realpath "$2")
data=$(realpath "$3")
bishops=$(realpath "$4")
mkdir -- "$5"
cd "$5"
sha256sum <"$data/base.tsv" |cut -d' ' -f1 >source.sha256
BITS=21 bash "$p/import.sh" "$b" "$exe" "$data/base.tsv" pool
cp "$data/roots" j39
cut -f1 "$bishops" >bishop
head -48 "$data/plan" |cut -f1 >close
cat j39 bishop close |awk '!s[$0]++' |"$b/check" --positions >targets
"$b/graft" "$data/base.tsv" targets >direct
awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a)' direct j39 >held
for x in j39 bishop close;do
    SLOTS=262144 bash "$p/run.sh" "$b" "$exe" pool "$x" "trial-$x"
done
SLOTS=2097152 bash "$p/run.sh" "$b" "$exe" pool held held-2m
