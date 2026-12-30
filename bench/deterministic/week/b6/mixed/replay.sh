#!/usr/bin/env bash
# Verify separate strategies. The selected White replies on one route
# cannot fill in missing Black defenses on another.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../..")}
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$d/cut.cpp" -o cut
gzip -dc "$week/b6/siblings.tsv.gz" >original
gzip -dc "$week/bishop/proofs.tsv.gz" >bishop
for n in 0 1 2 3;do zstd -qdc "$week/b6/reorder/rank$n/trees.zst";done >extra
cat original bishop extra >pool
base=$(cat "$week/b6/open.txt")
gzip -dc "$d/bd1.tsv.gz" >bd1
[[ $(wc -l <bd1) == 14 ]]
cat bd1 >>pool
sed "s/^${base}b2b3/${base}b2b4/" bd1 >>pool
for r in A B C D;do
    gzip -dc "$week/b6/duel/$r/combined.tsv.gz" |awk -v k="${base}b2b4c6b4" '$1==k' >>pool
done
for name in original c1 d1 e1 b3 b4;do
    ./cut "$name" <"$week/b6/open.txt" >"$name.cut"
    awk '$1=="proof"{print $2}' "$name.cut" | sort >"$name.wanted"
    sort -cu "$name.wanted"
    awk '$1=="gap"{print $2}' "$name.cut" >"$name.gaps"
    tail -4 "$week/bishop/six.tsv" | cut -f1 | cmp - <(tail -4 "$name.gaps")
    if [[ $name == original ]];then head -1 "$name.gaps" | cmp - "$week/b6/open.txt";fi
    "$w/check" --positions <"$name.gaps" >"$name.positions"
    awk -F'\t' 'NR==FNR {want[$1]=1;next} $1 in want' "$name.wanted" pool >"$name.proofs"
    "$w/check" <"$name.proofs" >"$name.checked"
    "$w/bits" <"$name.proofs" |cmp - "$name.checked"
    cut -f1 "$name.checked" |sort|cmp - "$name.wanted"
    awk -v name="$name" '
      NF!=3 || $2!=1 {exit 1}
      substr($1,22,4)=="a7b6"{a++;x+=$3;next}
      substr($1,22,4)=="c7b6"{c++;y+=$3;next}
      {exit 1}
      END {if(a!=(name=="original"?105:name=="b3"?119:name=="b4"?120:86) || c!=17)exit 1
           print name,a,x,c,y}' OFS='\t' "$name.checked" >>counts.tsv
done
cat counts.tsv
cmp counts.tsv "$d/counts.tsv"
cmp original.positions "$d/open.tsv"
cmp <(cut -f2 b3.positions) <(cut -f2 b4.positions)
[[ $(wc -l <b3.positions) == 14 ]]
# The keys here end on Black's turn. Keep them separate from White wins.
gzip -dc "$d/king.tsv.gz" >b3.black
sed "s/^${base}b2b3/${base}b2b4/" b3.black >b4.black
for name in b3 b4;do
    awk '$1=="refuted"{print $2}' "$name.cut"|sort >"$name.losing"
    "$w/check" <"$name.black" >"$name.black-verified"
    "$w/bits" <"$name.black" |cmp - "$name.black-verified"
    cut -f1 "$name.black-verified"|sort|cmp - "$name.losing"
    awk 'NF!=3 || $2!=1 {exit 1} {n+=$3} END{if(NR!=15||n!=2260)exit 1}' "$name.black-verified"
done
