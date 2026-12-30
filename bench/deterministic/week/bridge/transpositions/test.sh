#!/usr/bin/env bash
# Build fixtures from the archived proofs. No table files or server required.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: bash test.sh TOOLS NEW_DIRECTORY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
p=$week/recovery/strike/ten-g3/pilot
r=$week/b6/reorder
w=$week/bishop/lab/nh6/rg1
tools=$(realpath "$1")
mkdir -- "$2";cd "$2"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$p/ranks.cpp" -o ranks
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$r/routes.cpp" -o routes
./routes <"$r/../open.txt" >paths 2>earlier
awk 'NR<=6 {print $1 (NR<=3?"c1c2":"d1c2")}' paths >black.keys
[[ $(wc -l <black.keys) == 6 ]]
first=$(head -1 black.keys)
[[ "$first" == "$(cut -f1 "$r/kc2/reference")" ]]
zstd -qdc "$r/kc2/strategy.zst" | ./ranks decode black "$first" >black.dag
m=f7g6g1g6
zstd -qdc "$w/$m/win.zst" >white.dag
a=$(cut -f1 "$w/$m/verify")
b=${a/e1f2g8h6h1g1/h1g1g8h6e1f2}
printf '%s\n' "$a" "$b" >white.keys
for side in black white;do
    if [[ $side == black ]];then expected=$r/kc2/reference;else expected=$w/$m/verify;fi
    awk 'BEGIN{FS=OFS="\t"}FILENAME==ARGV[1]{if(NF!=6||NR!=1)exit 1
        tail=substr($0,length($1)+1);next}{print $1 tail}' "$expected" "$side.keys" >"$side.expected"
    for kind in array bits;do
        "$tools/$side-$kind" "$side.dag" <"$side.keys" |cmp - "$side.expected"
    done
done
# No partial rows may escape on an invalid key or graph.
reject(){
    if "$tools/$1" "$2" <"$3" >bad.out 2>bad.err;then
        echo "accepted invalid case $1 $2 $3" >&2;exit 1
    fi
    [[ ! -s bad.out && -s bad.err ]]
}
printf '%s\n' "$a" "$a" >dup
printf '%s\n' "$a" "${b%????}" >other
printf '%s\n' "$a" "xg1f3g8f6f3g1f6g8" >cycle
printf '%s\n' "$a" "xc2c4b7b5d2d4" >quiet
sed '$d' white.dag >short
{ cat white.dag;echo a1a1; } >extra
: >empty
for v in array bits;do
    for f in dup other cycle quiet empty;do reject white-"$v" white.dag "$f";done
    for f in short extra;do reject white-"$v" "$f" white.keys;done
    reject black-"$v" white.dag white.keys
done
bash "$d/check.sh" "$tools" white white.dag <white.keys |cmp - white.expected
if bash "$d/check.sh" "$tools" white white.dag <other >mismatch 2>err;then exit 1;fi
[[ ! -s mismatch ]]
echo "PASS six Black histories, two White histories, 16 rejected inputs"
