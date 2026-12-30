#!/usr/bin/env bash
# Compare both histories of each transposition with independent clocks.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
g++ -O3 -std=c++23 -I"$week/../../.." "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
k=$(head -1 "$d/../rxb1/roots")
mkdir streams
add(){
    ((++i))
    ln "$1" "streams/$i.dag"
    printf '%s\t1\n' "$k$2" >>manifest
}
i=0
for file in "$d"/wins/*.zst;do
    suffix=${file##*/}
    suffix=${suffix%.zst}
    zstd -qdc "$file" |./ranks decode white "$k$suffix" >stream 2>>sizes
    add stream "$suffix"
    case "$suffix" in
        a7a6b1d1e7f6) add stream e7f6b1d1a7a6 ;;
        e7f6b1d1f6g7) add stream e7f8b1d1f8g7 ;;
    esac
    rm stream
done
"$v/verify" streams <manifest >array &
pid=$!
"$v/verifybits" streams <manifest >bits
wait "$pid"
cmp array bits
cut -f1 manifest|cmp - <(cut -f1 array)
awk 'NF!=6||$2!=1||seen[$1]++{exit 1}' array
sort array|cmp - "$d/signed"
for pair in 'a7a6b1d1e7f6 e7f6b1d1a7a6' 'e7f6b1d1f6g7 e7f8b1d1f8g7';do
    for s in $pair;do echo "$k$s";done |"$w/check" --positions >pair
    [[ $(awk '{print $2,$3,$4,$5}' pair|sort -u|wc -l) == 1 ]]
    if [[ $pair == a7a6* ]];then
        [[ $(awk '{print $6}' pair|paste -sd, -) == 2,0 ]]
    else
        [[ $(awk '{print $6}' pair|paste -sd, -) == 3,3 ]]
    fi
    cut -f2- pair
done
echo "${k}e7f6b1d1" |"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
awk -v k="${k}e7f6b1d1" 'index($1,k)==1{print $1}' array|sort >checked
comm -13 legal checked|cmp - /dev/null
comm -23 legal checked >gaps
printf '%s\n' "${k}e7f6b1d1f6g5" "${k}e7f6b1d1f6g6"|cmp - gaps
wc -l array legal checked gaps
