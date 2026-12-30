#!/usr/bin/env bash
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: swap.sh WHITE_CHECKERS COMPACT_REPLAY NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
w=$(realpath "$1")
in=$(realpath "$2")
mkdir "$3";cd "$3"
p=$(cat "$here/../dxe6/anchor")f2f4g5f4h2h4e8d7b4b5
orig=${p}d7c6b5c6f4f3e2f3
root=${p}f4f3e2f3d7c6
alt=${root}b5c6
printf '%s\t1\n' "$root" >parent.manifest
awk -v k="$orig" -v dst="$alt" 'BEGIN{OFS="\t"} index($1,k)==1{$1=dst substr($1,length(k)+1);print}' "$in/all" >known
sed "s/^$orig/$alt/" "$here/../dxe6/kc6.manifest" >manifest
mkdir child
for i in 1 2;do zstd -dc "$here/../dxe6/kc6-$i.zst" >child/$i.dag;done
: >empty
/usr/bin/time -f "%e\t%M" -o join.time "$w/join" "$root" empty known parent manifest child >uncovered
[[ ! -s uncovered ]]
for v in verify verifybits;do
    /usr/bin/time -f "%e\t%M" -o "parent.$v.time" "$w/$v" parent <parent.manifest >"parent.$v.tsv"
    awk -v k="$root" '$1!=k || $2!=1 || NF!=6{exit 1} END{if(NR!=1)exit 1}' "parent.$v.tsv"
done
cmp parent.verify.tsv parent.verifybits.tsv
cat parent.verify.tsv
