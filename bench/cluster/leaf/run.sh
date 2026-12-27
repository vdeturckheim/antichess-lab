#!/usr/bin/env bash
# From an empty output directory containing solve, seal and either tasks or
# one compressed 3500-row benchmark fixture passed in argument two.
set -euo pipefail
ulimit -c 0
export LC_ALL=C OMP_NUM_THREADS=3
: "${WDL:?directory of WDL files}"
p=$(realpath "$1")
test ! -e results.db && test ! -e private
mkdir private
if (( $#==2 ));then
    gzip -dc "$2" >tasks
    tail -1500 tasks >challenge
    awk '!seen[$0]++' tasks >unique
    mv unique tasks
    journals=(pilot-baseline.tsv)
else
    ./solve baseline 10000 first <tasks >initial
    awk -F'[,\t]' 'NR==FNR{if(!$2)a[$1]=1;next}$1 in a' first.csv tasks >remaining
    head -1500 remaining >challenge
    ./solve baseline 50000 deeper <remaining >second
    journals=(first.tsv deeper.tsv)
fi
head -2000 tasks >pilot
for mode in baseline guide;do
    ./solve "$mode" 10000 "pilot-$mode" <pilot >>pilot-times
    ./solve "$mode" 100000 "hard-$mode" <challenge >>hard-times
done
./seal "${journals[@]}" pilot-guide.tsv hard-baseline.tsv hard-guide.tsv >coverage 2>added
sqlite3 results.db <"$p/bench/cluster/cache/catalog.sql" >dbcheck
test "$(sqlite3 results.db 'select count(*) from evidence')" = "$(wc -l <tasks)"
test "$(sqlite3 results.db 'select count(*) from solved')" = "$(wc -l <private/certificates.tsv)"
sha256sum tasks results.db private/certificates.tsv >SHA256SUMS
touch complete
