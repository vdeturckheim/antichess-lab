#!/usr/bin/env bash
# Assemble reusable strategies from the lab's own archived e3 trees.
set -euo pipefail
repo=$(realpath "$1")
mkdir e3
cd e3
export LC_ALL=C
mkdir json
tar -xzf "$repo/bench/minimum/proofs.tar.gz" -C json
cut -f2- "$repo/bench/minimum/input.tsv" >inputs
for dir in "$repo"/bench/frontier/results/*;do
    [[ -f "$dir/proofs.tar.gz" && -f "$dir/input.tsv" ]] || continue
    tar --skip-old-files -xzf "$dir/proofs.tar.gz" -C json
    cat "$dir/input.tsv" >>inputs
done
key=$(sed -n '13p' "$repo/bench/frontier/critical.tsv"|cut -f1)
sed -n '13p' "$repo/bench/frontier/critical.tsv" >>inputs
gzip -dc "$repo/bench/frontier/results/thirteen/proof.json.gz" >"json/$key.json"
awk -F'\t' '$1~/^e2e3/ && NF==2 {if(($1 in f)&&f[$1]!=$2)exit 1;f[$1]=$2}
    END{for(k in f)print k"\t"f[k]}' inputs |sort >candidate
while IFS=$'\t' read -r key fen;do
    [[ $key =~ ^[a-h1-8qknrb]+$ && -s json/$key.json ]] || continue
    printf '%s\t%s\n' "$key" "$fen" >>roots
    printf '%s\t' "$key"
    tr -d '\n' <"json/$key.json"
    printf '\n'
done <candidate >journal
g++ -O3 -mcpu=native -std=c++20 -I"$repo" "$repo/bench/c4gpu/early/harvest.cpp" -o harvest
cat roots ../targets >registered
./harvest registered ../targets journal >hits 2>results
cat results
