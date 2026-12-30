#!/usr/bin/env bash
# No GPU, worker or private data needed.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
inc=()
if [[ -n ${SQLITE_INCLUDE:-} ]];then inc+=(-I"$SQLITE_INCLUDE");fi
"${CXX:-g++}" -std=c++23 -O2 "${inc[@]}" "$p/test.cpp" -l:libsqlite3.so.0 -o unit
./unit
gzip -dc "$p/parents.tsv.gz" >parents
"$b/check" <parents >signs
"$b/bits" <parents|cmp - signs
awk -F'\t' '
    FILENAME==ARGV[1]{s[$1]=$2;next}
    FILENAME==ARGV[2]{if(FNR>1){split($0,a,",");expected[a[1]]=a[7]};next}
    FNR>1{if(!($1 in expected)||seen[$1,$2]++||!($2 in s)||$3!=s[$2])exit 1
        n[$1]++;used[$2]}
    END{if(length(used)!=length(s))exit 1
        for(a1 in expected)if(n[a1]!=expected[a1])exit 1}
' signs "$p/paired.csv" "$p/membership.tsv"
echo 'PASS checkpoint restore, higher-budget retry, rollback and parent replay'
