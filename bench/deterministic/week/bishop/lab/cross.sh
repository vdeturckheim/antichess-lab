#!/usr/bin/env bash
# Replay actual 1.e3 subtrees at 1.c4 histories. No reflection or inversion.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../..")
w=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
while read -r archive file;do
    [[ $file =~ ^e2e3[a-h1-8nbrqk]+\.json$ ]]
    printf 'x%s\t' "${file%.json}"
    tar --warning=no-unknown-keyword -xzOf "$repo/$archive" "$file" |tr -d '\n'
    echo
done <"$d/sources" >old
gzip -dc "$d/support.tsv.gz" "$d/queens.tsv.gz" >new
"$w/check" --positions <"$d/e3.keys" >dest
for src in old new;do
    "$w/graft" "$src" dest >found
    "$w/check" <found >signs
    "$w/bits" <found |cmp - signs
    cut -f1 signs |cmp - "$d/e3.keys"
    cut -f1,2 signs >"$src.values"
done
cmp old.values new.values
[[ $(wc -l <old.values) == 111 ]]
# Confirm that one and the same strategy works at both histories.
"$w/check" --positions <"$d/crossing.txt" >pair
awk '$2!="8/8/8/8/8/2R5/8/4k3" || $3!="b" || $6!=3{exit 1}END{if(NR!=2)exit 1}' pair
"$w/graft" old pair >both
"$w/check" <both >signs
"$w/bits" <both |cmp - signs
awk '$2!=-1 || $3!=52{exit 1} END{if(NR!=2)exit 1}' signs
cut -f2 both |sort -u >unique
[[ $(wc -l <unique) == 1 ]]
echo 'PASS 111 shared histories and the same 52-node strategy at both prefixes'
