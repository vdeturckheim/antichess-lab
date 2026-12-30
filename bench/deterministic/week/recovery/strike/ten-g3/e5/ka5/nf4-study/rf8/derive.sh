#!/usr/bin/env bash
# Check that pooling the donor paths yields the selected plan.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
d=$(cd "$(dirname "$0")" && pwd)
derive=$(realpath "$1")
mkdir "$2";cd "$2"
mkdir empty
zstd -qdc "$d/donors.zst" >donors
key=$(cut -f1 "$d/verify.tsv")
rc=0
WDL=$PWD/empty JOIN_SELECT=1 "$derive" "$key" donors /dev/null stage >gaps || rc=$?
[[ $rc == 2 ]]
awk '{pieces=$3;gsub(/[^a-zA-Z]/,"",pieces);++n[length(pieces)]}
     $2!="missing"{exit 1}
     END{if(NR!=1132||n[3]!=26||n[4]!=1106)exit 1}' gaps
zstd -qdc "$d/plan.zst" |cmp - stage/proposal
printf '%s\n' "$key" >stage/request.tsv
cp stage/proposal stage/plan
