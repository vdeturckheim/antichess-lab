#!/usr/bin/env bash
# Screen every alternative on the saved White line, one rank per worker.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $3 =~ ^[0-3]$ ]] || exit 2
w=$(realpath "$1")
owner=$(realpath "$2")
r=$3
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../..")
mkdir "$4";cd "$4"
g++ -O3 -std=c++23 -I"$repo" "$d/successors.cpp" -o successors
case $r in
 0) plies='8 16';;
 1) plies='5 10 13';;
 2) plies='4 9 12';;
 3) plies='7 11 17';;
esac
root=$(cat "$d/../open.txt")
for n in $plies;do echo "${root:0:8*n-7}";done >stems
./successors -1 <stems |sort >possible
awk -F'\t' -v k="$root" 'index(k,$1)!=1' possible >arms
export SCOUT_POLICY=counter128 SCOUT_GROUP=0 SCOUT_PARENTS=0
function sweepRank {
    local file=$1 caps=$2
    awk -F'\t' '$3!=0' "$file" >"$file.todo"
    if [[ ! -s "$file.todo" ]];then return 1;fi
    /usr/bin/time -o "$file.time" -f '%e %U %M %x' nice -n16 "$w/scout" "$owner" "$w/check" "$w/bits" "$file.gpu" "$caps" <"$file.todo"
    tail -1 "$file.gpu/rounds.tsv"
}
sweepRank arms 256000,1700000,6200000
awk -F'\t' 'FILENAME==ARGV[1]{won[$1];next} $3!=0&&!($1 in won){print $1}' arms.gpu/signs.tsv arms >open1
./successors 1 <open1|sort >defenses
sweepRank defenses 160000,1000000,4600000
function joinRank {
    local name=$1
    cat arms.gpu/proofs.tsv defenses.gpu/proofs.tsv "${@:2}" >"$name.input"
    "$w/combine" open1 "$name.input" >"$name.new"
    cat "$name.input" "$name.new" |awk -F'\t' '!seen[$1]++' >"$name.trees"
    "$w/check" <"$name.trees" >"$name.sign"
    "$w/bits" <"$name.trees" |cmp - "$name.sign"
    awk -F'\t' -v OFS='\t' 'FILENAME==ARGV[1]{s[$1]=$2;next} FILENAME==ARGV[2]{n[$5]++;w[$5]+=(s[$1]==1);b[$5]+=(s[$1]==-1);next}
    {print $1,0+s[$1],n[$1]+0,w[$1]+0,b[$1]+0,n[$1]-w[$1]-b[$1]}' "$name.sign" defenses arms >"$name.report"
    awk -F'\t' 'FILENAME==ARGV[1]{s[$1]=$2;next} $3!=0 && !s[$1] && !s[$5]{print $1}' "$name.sign" defenses >"$name.gaps"
}
joinRank before
wc -l arms open1 defenses before.gaps
./successors -1 <before.gaps|sort >alternatives
sweepRank alternatives 48000,320000,2200000
cat arms.gpu/proofs.tsv defenses.gpu/proofs.tsv alternatives.gpu/proofs.tsv >deep
"$w/combine" before.gaps deep >recovered
joinRank after recovered
wc -l alternatives recovered after.gaps
touch DONE
