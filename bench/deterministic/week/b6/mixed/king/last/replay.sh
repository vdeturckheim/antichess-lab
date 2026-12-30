#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: replay.sh SHORTCUT-BIN NEW-DIR" >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../..")}
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
base=$(cat "$week/b6/open.txt")
cc=("${CXX:-g++}" -O3 -std=c++23 -I"$repo")
"${cc[@]}" "$d/audit.cpp" -o audit
./audit <"$week/b6/open.txt" >targets
awk '$1 ~ /_gap$/{print $2}' targets|"$w/check" --positions >open.tsv
gzip -dc "$d/proofs.gz" >trees
awk '$1~/^king_tree$|^b2b3_.*_tree$|^b2b3_white$/{print $2}' targets |sort >stored
sort -cu stored
cut -f1 trees|sort|cmp - stored
sed -n "s/^${base}d2c2c6a7b2b3/${base}d2c2c6a7b2b4/p" trees >>trees2
cat trees trees2 >all
awk '$1 ~ /_(tree|white)$/{print $2}' targets |sort >keys
sort -cu keys
"$w/check" <all >checked
"$w/bits" <all|cmp - checked
cut -f1 checked|sort|cmp - keys
awk 'NF!=3||$2!=1{exit 1}{n+=$3} END{if(NR!=115||n!=127449)exit 1;print NR,n}' checked

# The graph has far too many repeated visits to unfold. Each checker
# traverses the policy under the literal prefix, independently.
mkdir stream
zstd -qdc "$d/bb5.zst" >stream/1.dag
awk '$1=="king_dag"{print $2 "\t1"}' targets >manifest
[[ $(wc -l <manifest) == 1 ]]
for v in verify verifybits;do
    "${cc[@]}" "$week/bridge/$v.cpp" -o "$v"
    "./$v" stream <manifest >"$v.row"
    cmp "$v.row" "$d/bb5.checked"
done
awk 'NF!=6||$2!=1{exit 1}' verify.row
cat verify.row
# A safety bound belongs to the set with no finite proof.
nx=$week/recovery/strike/nxh3/kd8
key="${base}d2c2c6a7c2b3a4b3f2f4"
awk -v k="$key" '$1=="king_gap"&&$2==k{n++}END{if(n!=1)exit 1}' targets
zstd -qdc "$d/f4.zst" >f4
for v in mail bits;do
    "${cc[@]}" "$nx/$v.cpp" -o "safe-$v"
    "./safe-$v" "$key" black <f4 >"$v.stats"
    cmp "$v.stats" "$d/f4.stats"
done
cat bits.stats
