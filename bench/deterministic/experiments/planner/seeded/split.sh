#!/usr/bin/env bash
# Chronological-file split. Try the later records without supplying their
# proofs to search. Exclude targets already covered by exact subtree reuse.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
exe=$(realpath "$2")
mkdir -- "$3"
cd "$3"
gzip -dc "$p/../tactics/line.tsv.gz" >early
gzip -dc "$p"/../tactics/{extension,closed}.tsv.gz >later
BITS=18 bash "$p/import.sh" "$b" "$exe" early seeds
cut -f1 later |"$b/check" --positions >targets
"$b/graft" early targets >direct
awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a){print $1}' direct targets >held
wc -l direct held
SLOTS=65536 BISHOP_FILTER=0 bash "$p/run.sh" "$b" "$exe" seeds held trial
"$b/check" <later >reference
for arm in plain pool;do
    awk 'FILENAME==ARGV[1]{s[$1]=$2;next}s[$1]!=$2{exit 1}' reference "trial/$arm.signs"
done
