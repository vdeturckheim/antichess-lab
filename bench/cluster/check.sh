#!/usr/bin/env bash
# Run from the repository root, CPU only.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -O2 -std=c++20 tests/replay.cpp -o "$tmp/replay"
prefix=
expected=97
case ${1:-short} in
    short) gzip -dc bench/c4gpu/early/auxiliary/{A,B,C,D}/aux1.tsv.gz >"$tmp/tasks" ;;
    long)
        prefix=long-
        expected=248
        gzip -dc bench/c4gpu/early/auxiliary/{A,B,C,D}/aux{1,3,4}.tsv.gz >"$tmp/tasks"
        ;;
    *) exit 1 ;;
esac
gzip -dc bench/cluster/${prefix}verdicts.tsv.gz >"$tmp/signs"
gzip -dc bench/cluster/${prefix}certificates.tsv.gz >"$tmp/trees"
awk -F'\t' 'FILENAME==ARGV[1]{fen[$1]=$2;next}
    FILENAME==ARGV[2]{if($2)want[$1]=$2;next}
    !($1 in want) || !($1 in fen) || NF!=2{exit 1}
    {print want[$1] "\t" fen[$1] "\t" $2;delete want[$1]}
    END{if(length(want))exit 1}' "$tmp/tasks" "$tmp/signs" "$tmp/trees" >"$tmp/jobs"
test "$(wc -l <"$tmp/jobs")" = "$expected"
while IFS=$'\t' read -r sign fen json; do
    echo "$json" >"$tmp/tree"
    result=$("$tmp/replay" "$fen" "$tmp/tree")
    [[ $sign:$result == 1:win,* || $sign:$result == -1:loss,* ]]
done <"$tmp/jobs"
echo "$expected certificates checked"
