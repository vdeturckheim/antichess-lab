#!/usr/bin/env bash
# Invoke only for the local worker that produced this verified stage.
set -euo pipefail
test -s delta
test ! -e imported
cp ../latest.tsv current
awk -F'\t' 'FILENAME==ARGV[1]{f[$1]=$4;s[$1]=$2;next}
    $1 in f {
        if($7!=f[$1] || ($2 && $2!=s[$1]))exit 1
        if(!$2)print $1
    }' manifest current >open
touch imported
while read -r key;do
    [[ $key =~ ^x[a-h1-8nrbqk]+$ ]]
    if ln "stage/$key.json" "../trees/$key.json" 2>/dev/null;then
        echo "$key" >>imported
    else
        test -e "../trees/$key.json"
    fi
done <open
wc -l imported
