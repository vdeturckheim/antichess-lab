#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$d/../../.."
g++ -O3 -std=c++20 -I. bench/c4gpu/early/lift.cpp -o "$tmp/lift"
cd "$tmp"
gzip -dc "$d/unseen.tsv.gz" >tasks
gzip -dc "$d/unseen-proofs.tsv.gz" >journal
for worker in A B C D;do
  for phase in scout deep;do
    dir=$worker.$phase
    mkdir "$dir"
    for f in tasks journal;do
      awk -F'\t' -v w="$worker" -v m="$phase" '$1==w && $2==m{print $3"\t"$4}' "$f" >"$dir/$f"
    done
    mv "$dir/journal" "$dir/certificates.tsv"
    ./lift "$dir" "$dir/check" "$dir/tasks" <"$dir/tasks"
    expected=$(awk -F, -v w="$worker" -v m="$phase" '$1==w&&$2==m&&$3==0{print $7}' "$d/unseen.csv")
    test "$(wc -l <"$dir/certificates.tsv")" = "$expected"
    test "$(awk -F'\t' '$2!=0{n++}END{print n+0}' "$dir/check/status.tsv")" = "$expected"
  done
done
